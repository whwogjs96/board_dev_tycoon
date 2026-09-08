import 'dart:async';

import '../repositories/game_session_repository.dart';

import 'payroll_expense_service.dart';
import 'welfare_expense_service.dart';

class EconomyExpenseSettlementService {
  EconomyExpenseSettlementService(
    this._payrollExpenseService,
    this._welfareExpenseService, {
    this.tickInterval = const Duration(seconds: 1),
  }) {
    if (!identical(
      _payrollExpenseService.sessionRepository,
      _welfareExpenseService.sessionRepository,
    )) {
      throw ArgumentError('급여와 복지는 동일한 게임 세션을 사용해야 합니다.');
    }
  }

  final PayrollExpenseService _payrollExpenseService;
  final WelfareExpenseService _welfareExpenseService;
  final Duration tickInterval;

  Timer? _timer;
  bool _isSettling = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;

  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(settle(tickInterval));
    });
  }

  Future<EconomyExpenseSettlementResult> settle(Duration elapsed) async {
    if (_isDisposed || _isSettling || elapsed.inSeconds <= 0) {
      return const EconomyExpenseSettlementResult.skipped();
    }

    _isSettling = true;
    try {
      final result = await _payrollExpenseService.sessionRepository.transact(
        (session) async {
          final payrollExpense = await _payrollExpenseService.expenseForState(
            session.currentState,
            elapsed,
          );
          final welfareResult = await _welfareExpenseService.applyTo(
            session,
            elapsedSeconds: elapsed.inSeconds,
            reserveMoney: payrollExpense,
          );
          final payrollResult = await _payrollExpenseService.applyTo(
            session,
            elapsedSeconds: elapsed.inSeconds,
          );
          return EconomyExpenseSettlementResult(
            payrollResult: payrollResult,
            welfareResult: welfareResult,
          );
        },
        isCancelled: () =>
            _isDisposed ||
            _payrollExpenseService.isDisposed ||
            _welfareExpenseService.isDisposed,
        onCancelled: () => const EconomyExpenseSettlementResult.skipped(),
      );
      _welfareExpenseService.notifyCommitted(result.welfareResult);
      return result;
    } finally {
      _isSettling = false;
    }
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

class EconomyExpenseSettlementResult {
  const EconomyExpenseSettlementResult({
    required this.payrollResult,
    required this.welfareResult,
  });

  const EconomyExpenseSettlementResult.skipped()
    : payrollResult = const PayrollExpenseResult.skipped(),
      welfareResult = const WelfareExpenseResult.skipped();

  final PayrollExpenseResult payrollResult;
  final WelfareExpenseResult welfareResult;
}
