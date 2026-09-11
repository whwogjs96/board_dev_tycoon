import 'dart:async';
import 'dart:math';

import '../models/developer.dart';
import '../models/game_session_state.dart';
import '../models/developer_grade.dart';
import '../models/payroll_debt_state.dart';
import '../models/payroll_policy.dart';
import '../models/payroll_priority.dart';
import '../models/welfare_effect.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import 'developer_trait_effect_calculator.dart';
import 'welfare_effect_calculator.dart';

class PayrollExpenseService {
  PayrollExpenseService(
    this._gameSessionRepository,
    this._developerRepository, {
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    this.tickInterval = const Duration(seconds: 1),
    this.payPeriod = defaultPayrollPeriod,
    this.resignationCountdownDuration = const Duration(seconds: 60),
  }) : _welfareEffectCalculator = welfareEffectCalculator,
       _developerTraitEffectCalculator = developerTraitEffectCalculator {
    if (payPeriod.inSeconds <= 0) {
      throw ArgumentError.value(
        payPeriod,
        'payPeriod',
        '급여 기준 시간은 0보다 커야 합니다.',
      );
    }
    if (resignationCountdownDuration.inSeconds <= 0) {
      throw ArgumentError.value(
        resignationCountdownDuration,
        'resignationCountdownDuration',
        '퇴사 카운트다운은 0보다 커야 합니다.',
      );
    }
  }

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final Duration tickInterval;
  final Duration payPeriod;
  final Duration resignationCountdownDuration;

  Timer? _timer;
  bool _isTicking = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;
  GameSessionRepository get sessionRepository => _gameSessionRepository;
  bool get isDisposed => _isDisposed;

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

      return await _apply(elapsedSeconds: tickInterval.inSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<PayrollExpenseResult> settle(Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || _isTicking || elapsedSeconds <= 0) {
      return const PayrollExpenseResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty) {
        return const PayrollExpenseResult.skipped();
      }

      return await _apply(elapsedSeconds: elapsedSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<int> expenseFor(Duration elapsed) async {
    return expenseForState(_gameSessionRepository.currentState, elapsed);
  }

  Future<int> expenseForState(GameSessionState state, Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || elapsedSeconds <= 0) {
      return 0;
    }
    final accrual = await _calculatePayrollAccrual(
      state,
      elapsedSeconds: elapsedSeconds,
    );
    return accrual.expense;
  }

  Future<PayrollExpenseResult> _apply({required int elapsedSeconds}) =>
      _gameSessionRepository.transact(
        (session) => applyTo(session, elapsedSeconds: elapsedSeconds),
        isCancelled: () => _isDisposed,
        onCancelled: () => const PayrollExpenseResult.skipped(),
      );

  Future<PayrollExpenseResult> applyTo(
    GameSessionTransaction session, {
    required int elapsedSeconds,
  }) async {
    final latestState = session.currentState;
    final accrual = await _calculatePayrollAccrual(
      latestState,
      elapsedSeconds: elapsedSeconds,
    );
    final payrollDues = accrual.dues;
    final totalSalary = accrual.totalSalary;
    final expense = accrual.expense;

    final paid = min(latestState.money, expense);
    final unpaid = expense - paid;
    final payrollDebts = Map<String, PayrollDebtState>.of(
      latestState.payrollDebts,
    );
    final debtIncreaseCalculation = _calculatePayrollDebtIncreases(
      _allocateUnpaid(payrollDues, unpaid, latestState.payrollPriorities),
      latestState.payrollDebtReductionRemainders,
      await _welfareEffectCalculator.percentFor(
        WelfareEffectType.payrollDebtSpeedPercent,
        latestState,
      ),
    );
    final debtIncreases = debtIncreaseCalculation.debtIncreases;
    for (final entry in debtIncreases.entries) {
      final currentDebt = payrollDebts[entry.key];
      payrollDebts[entry.key] = PayrollDebtState(
        unpaidAmount: (currentDebt?.unpaidAmount ?? 0) + entry.value,
        resignationCountdownSeconds:
            currentDebt?.resignationCountdownSeconds ?? 0,
      );
    }
    final payrollRiskResult = await _applyPayrollDebtRisk(
      latestState,
      payrollDues,
      payrollDebts,
      elapsedSeconds: elapsedSeconds,
    );
    final payrollAccrualRemainders = Map<String, int>.of(accrual.nextRemainders)
      ..removeWhere(
        (developerId, _) =>
            !payrollRiskResult.hiredDeveloperIds.contains(developerId),
      );
    final payrollDebtReductionRemainders =
        Map<String, int>.of(debtIncreaseCalculation.nextRemainders)
          ..removeWhere(
            (developerId, _) =>
                !payrollRiskResult.hiredDeveloperIds.contains(developerId),
          );
    final didChangeAccrualRemainders = !_sameIntMap(
      latestState.payrollAccrualRemainders,
      payrollAccrualRemainders,
    );
    final didChangeDebtReductionRemainders = !_sameIntMap(
      latestState.payrollDebtReductionRemainders,
      payrollDebtReductionRemainders,
    );

    if (paid > 0 ||
        debtIncreases.isNotEmpty ||
        payrollRiskResult.didChangeState ||
        didChangeAccrualRemainders ||
        didChangeDebtReductionRemainders) {
      session.save(
        latestState.copyWith(
          money: latestState.money - paid,
          hiredDeveloperIds: payrollRiskResult.hiredDeveloperIds,
          hiredDevelopers: payrollRiskResult.hiredDevelopers,
          payrollPriorities: payrollRiskResult.payrollPriorities,
          payrollDebts: payrollRiskResult.payrollDebts,
          payrollAccrualRemainders: payrollAccrualRemainders,
          payrollDebtReductionRemainders: payrollDebtReductionRemainders,
        ),
      );
    }

    return PayrollExpenseResult(
      totalSalary: totalSalary,
      expense: expense,
      paid: paid,
      unpaid: unpaid,
      debtIncreases: debtIncreases,
      resignedDeveloperIds: payrollRiskResult.resignedDeveloperIds,
    );
  }

  Future<_PayrollAccrualCalculation> _calculatePayrollAccrual(
    GameSessionState state, {
    required int elapsedSeconds,
  }) async {
    final dues = <_PayrollDue>[];
    final nextRemainders = <String, int>{};
    final payPeriodSeconds = payPeriod.inSeconds;

    for (final developerId in state.hiredDeveloperIds) {
      final previousRemainder =
          state.payrollAccrualRemainders[developerId] ?? 0;
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        if (previousRemainder > 0) {
          nextRemainders[developerId] = previousRemainder;
        }
        continue;
      }
      final salary = await _developerTraitEffectCalculator.salaryFor(developer);
      final numerator = previousRemainder + salary * elapsedSeconds;
      final amount = numerator ~/ payPeriodSeconds;
      final remainder = numerator % payPeriodSeconds;
      if (remainder > 0) {
        nextRemainders[developerId] = remainder;
      }
      dues.add(
        _PayrollDue(developer: developer, salary: salary, amount: amount),
      );
    }
    return _PayrollAccrualCalculation(
      dues: List.unmodifiable(dues),
      nextRemainders: Map.unmodifiable(nextRemainders),
    );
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

  _PayrollDebtIncreaseCalculation _calculatePayrollDebtIncreases(
    Map<String, int> debtIncreases,
    Map<String, int> currentRemainders,
    int reductionPercent,
  ) {
    final nextRemainders = Map<String, int>.of(currentRemainders);
    final clampedPercent = reductionPercent.clamp(0, 100);
    final reduced = <String, int>{};
    for (final entry in debtIncreases.entries) {
      final reductionNumerator =
          (nextRemainders[entry.key] ?? 0) + entry.value * clampedPercent;
      final reduction = reductionNumerator ~/ 100;
      final remainder = reductionNumerator % 100;
      final amount = entry.value - reduction;
      if (amount > 0) {
        reduced[entry.key] = amount;
      }
      if (remainder > 0) {
        nextRemainders[entry.key] = remainder;
      } else {
        nextRemainders.remove(entry.key);
      }
    }
    return _PayrollDebtIncreaseCalculation(
      debtIncreases: Map.unmodifiable(reduced),
      nextRemainders: Map.unmodifiable(nextRemainders),
    );
  }

  Future<_PayrollDebtRiskResult> _applyPayrollDebtRisk(
    GameSessionState state,
    List<_PayrollDue> dues,
    Map<String, PayrollDebtState> currentDebts, {
    required int elapsedSeconds,
  }) async {
    final debts = Map<String, PayrollDebtState>.of(currentDebts);
    final hiredDeveloperIds = Set<String>.of(state.hiredDeveloperIds);
    final hiredDevelopers = Map<String, Developer>.of(state.hiredDevelopers);
    final payrollPriorities = Map<String, PayrollPriority>.of(
      state.payrollPriorities,
    );
    final resignedDeveloperIds = <String>[];
    final resignationCountdownSeconds =
        await _resignationCountdownSecondsWithBonus(state);
    var didChangeState = false;

    for (final due in dues) {
      final developer = due.developer;
      final debt = debts[developer.id];
      if (debt == null) {
        continue;
      }

      final ratioPercent = _payrollDebtRatioPercent(
        debt.unpaidAmount,
        due.salary,
      );
      if (ratioPercent >= 300) {
        _resignDeveloper(
          developer.id,
          hiredDeveloperIds,
          hiredDevelopers,
          payrollPriorities,
          debts,
        );
        resignedDeveloperIds.add(developer.id);
        didChangeState = true;
        continue;
      }

      if (ratioPercent >= 200) {
        final nextCountdown = debt.resignationCountdownSeconds <= 0
            ? resignationCountdownSeconds
            : debt.resignationCountdownSeconds - elapsedSeconds;
        if (nextCountdown <= 0) {
          _resignDeveloper(
            developer.id,
            hiredDeveloperIds,
            hiredDevelopers,
            payrollPriorities,
            debts,
          );
          resignedDeveloperIds.add(developer.id);
        } else {
          debts[developer.id] = debt.copyWith(
            resignationCountdownSeconds: nextCountdown,
          );
        }
        didChangeState = true;
        continue;
      }

      if (debt.resignationCountdownSeconds > 0) {
        debts[developer.id] = debt.copyWith(resignationCountdownSeconds: 0);
        didChangeState = true;
      }
    }

    return _PayrollDebtRiskResult(
      payrollDebts: Map.unmodifiable(debts),
      hiredDeveloperIds: Set.unmodifiable(hiredDeveloperIds),
      hiredDevelopers: Map.unmodifiable(hiredDevelopers),
      payrollPriorities: Map.unmodifiable(payrollPriorities),
      resignedDeveloperIds: List.unmodifiable(resignedDeveloperIds),
      didChangeState: didChangeState,
    );
  }

  Future<int> _resignationCountdownSecondsWithBonus(
    GameSessionState state,
  ) async {
    final bonusPercent = await _welfareEffectCalculator.percentFor(
      WelfareEffectType.resignationCountdownPercent,
      state,
    );
    return applyPercentBonus(
      resignationCountdownDuration.inSeconds,
      bonusPercent,
    );
  }

  void _resignDeveloper(
    String developerId,
    Set<String> hiredDeveloperIds,
    Map<String, Developer> hiredDevelopers,
    Map<String, PayrollPriority> payrollPriorities,
    Map<String, PayrollDebtState> payrollDebts,
  ) {
    hiredDeveloperIds.remove(developerId);
    hiredDevelopers.remove(developerId);
    payrollPriorities.remove(developerId);
    payrollDebts.remove(developerId);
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
    this.resignedDeveloperIds = const [],
  });

  const PayrollExpenseResult.skipped()
    : totalSalary = 0,
      expense = 0,
      paid = 0,
      unpaid = 0,
      debtIncreases = const {},
      resignedDeveloperIds = const [];

  final int totalSalary;
  final int expense;
  final int paid;
  final int unpaid;
  final Map<String, int> debtIncreases;
  final List<String> resignedDeveloperIds;

  bool get didPay => paid > 0;
  bool get hasUnpaid => unpaid > 0;
}

int _payrollDebtRatioPercent(int unpaidAmount, int salary) {
  if (unpaidAmount <= 0 || salary <= 0) {
    return 0;
  }
  return unpaidAmount * 100 ~/ salary;
}

final _debtPriorityOrder = <PayrollPriority>[
  PayrollPriority.early,
  PayrollPriority.normal,
  PayrollPriority.protected,
];

final class _PayrollDue {
  const _PayrollDue({
    required this.developer,
    required this.salary,
    required this.amount,
  });

  final Developer developer;
  final int salary;
  final int amount;
}

final class _PayrollAccrualCalculation {
  const _PayrollAccrualCalculation({
    required this.dues,
    required this.nextRemainders,
  });

  final List<_PayrollDue> dues;
  final Map<String, int> nextRemainders;

  int get totalSalary => dues.fold<int>(0, (sum, due) => sum + due.salary);
  int get expense => dues.fold<int>(0, (sum, due) => sum + due.amount);
}

final class _PayrollDebtIncreaseCalculation {
  const _PayrollDebtIncreaseCalculation({
    required this.debtIncreases,
    required this.nextRemainders,
  });

  final Map<String, int> debtIncreases;
  final Map<String, int> nextRemainders;
}

final class _PayrollRemainder {
  const _PayrollRemainder({required this.due, required this.remainder});

  final _PayrollDue due;
  final int remainder;
}

final class _PayrollDebtRiskResult {
  const _PayrollDebtRiskResult({
    required this.payrollDebts,
    required this.hiredDeveloperIds,
    required this.hiredDevelopers,
    required this.payrollPriorities,
    required this.resignedDeveloperIds,
    required this.didChangeState,
  });

  final Map<String, PayrollDebtState> payrollDebts;
  final Set<String> hiredDeveloperIds;
  final Map<String, Developer> hiredDevelopers;
  final Map<String, PayrollPriority> payrollPriorities;
  final List<String> resignedDeveloperIds;
  final bool didChangeState;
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
  final salary = a.salary.compareTo(b.salary);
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

bool _sameIntMap(Map<String, int> a, Map<String, int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
