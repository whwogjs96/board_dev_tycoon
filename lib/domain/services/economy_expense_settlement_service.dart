import 'dart:async';

import 'payroll_expense_service.dart';
import 'welfare_expense_service.dart';

class EconomyExpenseSettlementService {
  EconomyExpenseSettlementService(
    this._payrollExpenseService,
    this._welfareExpenseService, {
    this.tickInterval = const Duration(seconds: 1),
  });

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
      final payrollExpense = await _payrollExpenseService.expenseFor(elapsed);
      final welfareResult = await _welfareExpenseService.settleWithReserve(
        elapsed,
        reserveMoney: payrollExpense,
      );
      final payrollResult = await _payrollExpenseService.settle(elapsed);

      return EconomyExpenseSettlementResult(
        payrollResult: payrollResult,
        welfareResult: welfareResult,
      );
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
