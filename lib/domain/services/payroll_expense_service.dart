import 'dart:async';
import 'dart:math';

import '../models/developer.dart';
import '../models/developer_grade.dart';
import '../models/payroll_debt_state.dart';
import '../models/payroll_priority.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';

class PayrollExpenseService {
  PayrollExpenseService(
    this._gameSessionRepository,
    this._developerRepository, {
    this.tickInterval = const Duration(seconds: 1),
    this.payPeriod = const Duration(seconds: 60),
  }) {
    if (payPeriod.inSeconds <= 0) {
      throw ArgumentError.value(
        payPeriod,
        'payPeriod',
        '급여 기준 시간은 0보다 커야 합니다.',
      );
    }
  }

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final Duration tickInterval;
  final Duration payPeriod;

  Timer? _timer;
  bool _isTicking = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;

  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(tick());
    });
  }

  Future<PayrollExpenseResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const PayrollExpenseResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty) {
        return const PayrollExpenseResult.skipped();
      }

      final payrollDues = await _payrollDues();
      final totalSalary = payrollDues.fold<int>(
        0,
        (sum, due) => sum + due.developer.salary,
      );
      final expense = payrollDues.fold<int>(0, (sum, due) => sum + due.amount);
      if (expense <= 0) {
        return PayrollExpenseResult(
          totalSalary: totalSalary,
          expense: 0,
          paid: 0,
          unpaid: 0,
        );
      }

      final latestState = _gameSessionRepository.currentState;
      final paid = min(latestState.money, expense);
      final unpaid = expense - paid;
      final payrollDebts = Map<String, PayrollDebtState>.of(
        latestState.payrollDebts,
      );
      final debtIncreases = _allocateUnpaid(
        payrollDues,
        unpaid,
        latestState.payrollPriorities,
      );
      for (final entry in debtIncreases.entries) {
        final currentDebt = payrollDebts[entry.key];
        payrollDebts[entry.key] = PayrollDebtState(
          unpaidAmount: (currentDebt?.unpaidAmount ?? 0) + entry.value,
          resignationCountdownSeconds:
              currentDebt?.resignationCountdownSeconds ?? 0,
        );
      }

      if (paid > 0 || debtIncreases.isNotEmpty) {
        _gameSessionRepository.save(
          latestState.copyWith(
            money: latestState.money - paid,
            payrollDebts: payrollDebts,
          ),
        );
      }

      return PayrollExpenseResult(
        totalSalary: totalSalary,
        expense: expense,
        paid: paid,
        unpaid: unpaid,
        debtIncreases: debtIncreases,
      );
    } finally {
      _isTicking = false;
    }
  }

  Future<List<_PayrollDue>> _payrollDues() async {
    final state = _gameSessionRepository.currentState;
    final result = <_PayrollDue>[];

    for (final developerId in state.hiredDeveloperIds) {
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      final amount =
          developer.salary * tickInterval.inSeconds ~/ payPeriod.inSeconds;
      if (amount <= 0) {
        continue;
      }
      result.add(_PayrollDue(developer: developer, amount: amount));
    }
    return result;
  }

  Map<String, int> _allocateUnpaid(
    List<_PayrollDue> dues,
    int unpaid,
    Map<String, PayrollPriority> priorities,
  ) {
    if (unpaid <= 0 || dues.isEmpty) {
      return const {};
    }

    var remaining = unpaid;
    final allocations = <String, int>{};
    for (final priority in _debtPriorityOrder) {
      if (remaining <= 0) {
        break;
      }
      final group = dues
          .where(
            (due) =>
                (priorities[due.developer.id] ?? PayrollPriority.normal) ==
                priority,
          )
          .toList(growable: false);
      if (group.isEmpty) {
        continue;
      }
      final groupDue = group.fold<int>(0, (sum, due) => sum + due.amount);
      final amount = min(remaining, groupDue);
      final groupAllocations = _allocateWithinSamePriority(group, amount);
      for (final entry in groupAllocations.entries) {
        allocations.update(
          entry.key,
          (value) => value + entry.value,
          ifAbsent: () => entry.value,
        );
      }
      remaining -= amount;
    }
    return Map.unmodifiable(allocations);
  }

  Map<String, int> _allocateWithinSamePriority(
    List<_PayrollDue> dues,
    int amount,
  ) {
    if (amount <= 0 || dues.isEmpty) {
      return const {};
    }

    final totalDue = dues.fold<int>(0, (sum, due) => sum + due.amount);
    final allocations = <String, int>{};
    final remainders = <_PayrollRemainder>[];
    var assigned = 0;
    for (final due in dues) {
      final numerator = amount * due.amount;
      final base = min(due.amount, numerator ~/ totalDue);
      allocations[due.developer.id] = base;
      assigned += base;
      remainders.add(
        _PayrollRemainder(due: due, remainder: numerator % totalDue),
      );
    }

    remainders.sort(_compareRemainder);
    var remaining = amount - assigned;
    while (remaining > 0) {
      var changed = false;
      for (final remainder in remainders) {
        if (remaining <= 0) {
          break;
        }
        final id = remainder.due.developer.id;
        final current = allocations[id] ?? 0;
        if (current >= remainder.due.amount) {
          continue;
        }
        allocations[id] = current + 1;
        remaining -= 1;
        changed = true;
      }
      if (!changed) {
        break;
      }
    }
    allocations.removeWhere((_, amount) => amount <= 0);
    return Map.unmodifiable(allocations);
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

class PayrollExpenseResult {
  const PayrollExpenseResult({
    required this.totalSalary,
    required this.expense,
    required this.paid,
    required this.unpaid,
    this.debtIncreases = const {},
  });

  const PayrollExpenseResult.skipped()
    : totalSalary = 0,
      expense = 0,
      paid = 0,
      unpaid = 0,
      debtIncreases = const {};

  final int totalSalary;
  final int expense;
  final int paid;
  final int unpaid;
  final Map<String, int> debtIncreases;

  bool get didPay => paid > 0;
  bool get hasUnpaid => unpaid > 0;
}

final _debtPriorityOrder = <PayrollPriority>[
  PayrollPriority.early,
  PayrollPriority.normal,
  PayrollPriority.protected,
];

final class _PayrollDue {
  const _PayrollDue({required this.developer, required this.amount});

  final Developer developer;
  final int amount;
}

final class _PayrollRemainder {
  const _PayrollRemainder({required this.due, required this.remainder});

  final _PayrollDue due;
  final int remainder;
}

int _compareRemainder(_PayrollRemainder a, _PayrollRemainder b) {
  final remainder = b.remainder.compareTo(a.remainder);
  if (remainder != 0) {
    return remainder;
  }
  return _comparePayrollDueTie(a.due, b.due);
}

int _comparePayrollDueTie(_PayrollDue a, _PayrollDue b) {
  final grade = _gradeRank(
    a.developer.grade,
  ).compareTo(_gradeRank(b.developer.grade));
  if (grade != 0) {
    return grade;
  }
  final salary = a.developer.salary.compareTo(b.developer.salary);
  if (salary != 0) {
    return salary;
  }
  return a.developer.id.compareTo(b.developer.id);
}

int _gradeRank(DeveloperGrade grade) {
  return switch (grade) {
    DeveloperGrade.d => 0,
    DeveloperGrade.c => 1,
    DeveloperGrade.b => 2,
    DeveloperGrade.a => 3,
    DeveloperGrade.s => 4,
  };
}
