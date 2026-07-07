import 'dart:async';
import 'dart:math';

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

      final totalSalary = await _totalSalary();
      final expense =
          totalSalary * tickInterval.inSeconds ~/ payPeriod.inSeconds;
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
      if (paid > 0) {
        _gameSessionRepository.save(
          latestState.copyWith(money: latestState.money - paid),
        );
      }

      return PayrollExpenseResult(
        totalSalary: totalSalary,
        expense: expense,
        paid: paid,
        unpaid: unpaid,
      );
    } finally {
      _isTicking = false;
    }
  }

  Future<int> _totalSalary() async {
    final state = _gameSessionRepository.currentState;
    var total = 0;

    for (final developerId in state.hiredDeveloperIds) {
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      total += developer.salary;
    }
    return total;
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
  });

  const PayrollExpenseResult.skipped()
    : totalSalary = 0,
      expense = 0,
      paid = 0,
      unpaid = 0;

  final int totalSalary;
  final int expense;
  final int paid;
  final int unpaid;

  bool get didPay => paid > 0;
  bool get hasUnpaid => unpaid > 0;
}
