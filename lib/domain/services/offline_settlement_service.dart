import 'auto_code_production_service.dart';
import 'payroll_expense_service.dart';
import 'welfare_expense_service.dart';

class OfflineSettlementService {
  const OfflineSettlementService(
    this._autoCodeProductionService,
    this._payrollExpenseService,
    this._welfareExpenseService, {
    this.maxSettlementDuration = const Duration(hours: 12),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AutoCodeProductionService _autoCodeProductionService;
  final PayrollExpenseService _payrollExpenseService;
  final WelfareExpenseService _welfareExpenseService;
  final Duration maxSettlementDuration;
  final DateTime Function() _now;

  Future<OfflineSettlementResult> settleFrom(DateTime? lastSavedAt) async {
    if (lastSavedAt == null) {
      return const OfflineSettlementResult.skipped();
    }

    final now = _now().toUtc();
    final elapsed = now.difference(lastSavedAt.toUtc());
    if (elapsed.inSeconds <= 0) {
      return const OfflineSettlementResult.skipped();
    }

    final appliedElapsed = elapsed > maxSettlementDuration
        ? maxSettlementDuration
        : elapsed;
    final autoCodeResult = await _autoCodeProductionService.settle(
      appliedElapsed,
    );
    final payrollResult = await _payrollExpenseService.settle(appliedElapsed);
    final welfareResult = await _welfareExpenseService.settle(appliedElapsed);

    return OfflineSettlementResult(
      elapsed: elapsed,
      appliedElapsed: appliedElapsed,
      producedCode: autoCodeResult.producedCode,
      appliedCode: autoCodeResult.appliedCode,
      operatingIncome: autoCodeResult.operatingIncome,
      completedProject: autoCodeResult.completedProject,
      payrollExpense: payrollResult.expense,
      payrollPaid: payrollResult.paid,
      payrollUnpaid: payrollResult.unpaid,
      resignedDeveloperIds: payrollResult.resignedDeveloperIds,
      welfareUpkeepCost: welfareResult.upkeepCost,
      welfarePaid: welfareResult.paid,
      disabledWelfareItemIds: welfareResult.disabledWelfareItemIds,
    );
  }
}

class OfflineSettlementResult {
  const OfflineSettlementResult({
    required this.elapsed,
    required this.appliedElapsed,
    required this.producedCode,
    required this.appliedCode,
    required this.operatingIncome,
    required this.completedProject,
    required this.payrollExpense,
    required this.payrollPaid,
    required this.payrollUnpaid,
    required this.resignedDeveloperIds,
    required this.welfareUpkeepCost,
    required this.welfarePaid,
    required this.disabledWelfareItemIds,
  });

  const OfflineSettlementResult.skipped()
    : elapsed = Duration.zero,
      appliedElapsed = Duration.zero,
      producedCode = 0,
      appliedCode = 0,
      operatingIncome = 0,
      completedProject = false,
      payrollExpense = 0,
      payrollPaid = 0,
      payrollUnpaid = 0,
      resignedDeveloperIds = const [],
      welfareUpkeepCost = 0,
      welfarePaid = 0,
      disabledWelfareItemIds = const {};

  final Duration elapsed;
  final Duration appliedElapsed;
  final int producedCode;
  final int appliedCode;
  final int operatingIncome;
  final bool completedProject;
  final int payrollExpense;
  final int payrollPaid;
  final int payrollUnpaid;
  final List<String> resignedDeveloperIds;
  final int welfareUpkeepCost;
  final int welfarePaid;
  final Set<String> disabledWelfareItemIds;

  bool get didSettle => appliedElapsed.inSeconds > 0;
  bool get wasCapped => elapsed > appliedElapsed;
}
