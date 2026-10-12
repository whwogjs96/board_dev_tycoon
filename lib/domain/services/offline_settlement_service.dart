import '../models/game_session_state.dart';
import '../models/welfare_item.dart';
import '../repositories/game_session_repository.dart';
import 'auto_code_production_service.dart';
import 'economy_expense_settlement_service.dart';
import 'game_tick_service.dart';
import 'payroll_expense_service.dart';
import 'welfare_expense_service.dart';

abstract interface class OfflineSettlementRunner {
  Future<OfflineSettlementResult> settlePeriod({
    required DateTime from,
    required DateTime until,
  });
}

class OfflineSettlementService implements OfflineSettlementRunner {
  OfflineSettlementService(
    this._gameTickService, {
    this.maxSettlementDuration = const Duration(hours: 12),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final GameTickService _gameTickService;
  final Duration maxSettlementDuration;
  final DateTime Function() _now;

  Future<OfflineSettlementResult> settleFrom(DateTime? lastSavedAt) async {
    if (lastSavedAt == null) {
      return const OfflineSettlementResult.skipped();
    }

    return settlePeriod(from: lastSavedAt, until: _now());
  }

  @override
  Future<OfflineSettlementResult> settlePeriod({
    required DateTime from,
    required DateTime until,
  }) async {
    final elapsed = until.toUtc().difference(from.toUtc());
    if (elapsed.inSeconds <= 0) {
      return const OfflineSettlementResult.skipped();
    }

    final appliedElapsed = elapsed > maxSettlementDuration
        ? maxSettlementDuration
        : elapsed;
    final calculation = await _settleChronologically(appliedElapsed.inSeconds);
    _gameTickService.notifyCommitted(
      GameTickResult(
        productionResult: calculation.autoCodeResult,
        expenseResult: calculation.expenseResult,
      ),
    );
    final autoCodeResult = calculation.autoCodeResult;
    final payrollResult = calculation.expenseResult.payrollResult;
    final welfareResult = calculation.expenseResult.welfareResult;

    return OfflineSettlementResult(
      elapsed: elapsed,
      appliedElapsed: appliedElapsed,
      producedCode: autoCodeResult.producedCode,
      maintainedCode: autoCodeResult.maintainedCode,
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

  Future<_OfflineSettlementCalculation> _settleChronologically(
    int elapsedSeconds,
  ) {
    return _gameTickService.sessionRepository.transact(
      (session) async {
        final accumulator = _OfflineSettlementAccumulator();
        var remainingSeconds = elapsedSeconds;

        while (remainingSeconds > 0) {
          final transitionSeconds = await _firstTransitionSeconds(
            session.currentState,
            remainingSeconds,
          );
          if (transitionSeconds == null) {
            await _applyInterval(session, remainingSeconds, accumulator);
            break;
          }

          final stableSeconds = transitionSeconds - 1;
          if (stableSeconds > 0) {
            await _applyInterval(session, stableSeconds, accumulator);
            remainingSeconds -= stableSeconds;
          }
          await _applyInterval(session, 1, accumulator);
          remainingSeconds -= 1;
        }

        return accumulator.toCalculation();
      },
      isCancelled: () => _gameTickService.isDisposed,
      onCancelled: _OfflineSettlementCalculation.skipped,
    );
  }

  Future<int?> _firstTransitionSeconds(
    GameSessionState state,
    int maxSeconds,
  ) async {
    if (!await _hasTransition(state, maxSeconds)) {
      return null;
    }

    var low = 1;
    var high = maxSeconds;
    while (low < high) {
      final middle = low + (high - low) ~/ 2;
      if (await _hasTransition(state, middle)) {
        high = middle;
      } else {
        low = middle + 1;
      }
    }
    return low;
  }

  Future<bool> _hasTransition(
    GameSessionState state,
    int elapsedSeconds,
  ) async {
    final simulation = GameSessionTransaction(state);
    await _gameTickService.applyTo(
      simulation,
      elapsedSeconds: elapsedSeconds,
      includeActiveEvents: false,
    );
    return _didChangeProductionFlow(state, simulation.currentState);
  }

  Future<void> _applyInterval(
    GameSessionTransaction session,
    int elapsedSeconds,
    _OfflineSettlementAccumulator accumulator,
  ) async {
    // 액티브 이벤트는 앱 실행 중에만 이익을 주므로 오프라인 구간에는 효과를 적용하지 않는다.
    final result = await _gameTickService.applyTo(
      session,
      elapsedSeconds: elapsedSeconds,
      includeActiveEvents: false,
    );
    accumulator.add(result.productionResult, result.expenseResult);
  }

  bool _didChangeProductionFlow(
    GameSessionState before,
    GameSessionState after,
  ) {
    return before.activeProjectId != after.activeProjectId ||
        !_sameMap(before.runningProductCounts, after.runningProductCounts) ||
        !_sameMap(
          before.productCompletionCounts,
          after.productCompletionCounts,
        ) ||
        !_sameMap(
          before.outsourceCompletionCounts,
          after.outsourceCompletionCounts,
        ) ||
        !_sameSet(before.activeWelfareItemIds, after.activeWelfareItemIds) ||
        !_sameSet(before.hiredDeveloperIds, after.hiredDeveloperIds) ||
        !_sameSet(before.activeIncentives.keys, after.activeIncentives.keys) ||
        !_sameSet(before.payrollDebts.keys, after.payrollDebts.keys) ||
        !_sameSet(
          _activeCountdownDeveloperIds(before),
          _activeCountdownDeveloperIds(after),
        );
  }

  Iterable<String> _activeCountdownDeveloperIds(GameSessionState state) {
    return state.payrollDebts.entries
        .where((entry) => entry.value.resignationCountdownSeconds > 0)
        .map((entry) => entry.key);
  }

  bool _sameSet<T>(Iterable<T> a, Iterable<T> b) {
    final aSet = a is Set<T> ? a : a.toSet();
    final bSet = b is Set<T> ? b : b.toSet();
    return aSet.length == bSet.length && aSet.containsAll(bSet);
  }

  bool _sameMap<K, V>(Map<K, V> a, Map<K, V> b) {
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
}

final class _OfflineSettlementAccumulator {
  int producedCode = 0;
  int maintenanceRequiredCode = 0;
  int maintainedCode = 0;
  int operatingIncome = 0;
  int appliedCode = 0;
  bool completedProject = false;
  int payrollExpense = 0;
  int payrollPaid = 0;
  int payrollUnpaid = 0;
  int welfareUpkeepCost = 0;
  int welfarePaid = 0;
  final Set<String> resignedDeveloperIds = {};
  final Set<String> disabledWelfareItemIds = {};
  final Map<String, WelfareItem> disabledWelfareItems = {};

  void add(
    AutoCodeProductionResult autoCodeResult,
    EconomyExpenseSettlementResult expenseResult,
  ) {
    producedCode += autoCodeResult.producedCode;
    maintenanceRequiredCode += autoCodeResult.maintenanceRequiredCode;
    maintainedCode += autoCodeResult.maintainedCode;
    operatingIncome += autoCodeResult.operatingIncome;
    appliedCode += autoCodeResult.appliedCode;
    completedProject = completedProject || autoCodeResult.completedProject;

    final payrollResult = expenseResult.payrollResult;
    payrollExpense += payrollResult.expense;
    payrollPaid += payrollResult.paid;
    payrollUnpaid += payrollResult.unpaid;
    resignedDeveloperIds.addAll(payrollResult.resignedDeveloperIds);

    final welfareResult = expenseResult.welfareResult;
    welfareUpkeepCost += welfareResult.upkeepCost;
    welfarePaid += welfareResult.paid;
    disabledWelfareItemIds.addAll(welfareResult.disabledWelfareItemIds);
    for (final item in welfareResult.disabledItems) {
      disabledWelfareItems[item.id] = item;
    }
  }

  _OfflineSettlementCalculation toCalculation() {
    return _OfflineSettlementCalculation(
      autoCodeResult: AutoCodeProductionResult(
        producedCode: producedCode,
        maintenanceRequiredCode: maintenanceRequiredCode,
        maintainedCode: maintainedCode,
        operatingIncome: operatingIncome,
        appliedCode: appliedCode,
        completedProject: completedProject,
      ),
      expenseResult: EconomyExpenseSettlementResult(
        payrollResult: PayrollExpenseResult(
          totalSalary: 0,
          expense: payrollExpense,
          paid: payrollPaid,
          unpaid: payrollUnpaid,
          resignedDeveloperIds: List.unmodifiable(resignedDeveloperIds),
        ),
        welfareResult: WelfareExpenseResult(
          upkeepCost: welfareUpkeepCost,
          paid: welfarePaid,
          disabledWelfareItemIds: Set.unmodifiable(disabledWelfareItemIds),
          disabledItems: List.unmodifiable(disabledWelfareItems.values),
        ),
      ),
    );
  }
}

final class _OfflineSettlementCalculation {
  const _OfflineSettlementCalculation({
    required this.autoCodeResult,
    required this.expenseResult,
  });

  const _OfflineSettlementCalculation.skipped()
    : autoCodeResult = const AutoCodeProductionResult.skipped(),
      expenseResult = const EconomyExpenseSettlementResult.skipped();

  final AutoCodeProductionResult autoCodeResult;
  final EconomyExpenseSettlementResult expenseResult;
}

class OfflineSettlementResult {
  const OfflineSettlementResult({
    required this.elapsed,
    required this.appliedElapsed,
    required this.producedCode,
    required this.maintainedCode,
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
      maintainedCode = 0,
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
  final int maintainedCode;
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
