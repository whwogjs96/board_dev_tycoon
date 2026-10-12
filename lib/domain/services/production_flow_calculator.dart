import 'dart:math';

import '../models/active_event_effect.dart';
import '../models/developer.dart';
import '../models/game_session_state.dart';
import '../models/payroll_policy.dart';
import '../models/project.dart';
import '../models/welfare_effect.dart';
import '../repositories/active_event_repository.dart';
import '../repositories/developer_repository.dart';
import '../repositories/equipment_repository.dart';
import '../repositories/project_repository.dart';
import '../repositories/welfare_repository.dart';
import '../use_cases/incentive_use_case.dart';
import 'developer_trait_effect_calculator.dart';
import 'welfare_effect_calculator.dart';
import 'welfare_shortage_penalty.dart';

class ProductionFlowCalculator {
  const ProductionFlowCalculator(
    this._developerRepository,
    this._projectRepository,
    this._welfareRepository,
    this._equipmentRepository,
    this._activeEventRepository,
    this._developerTraitEffectCalculator, {
    DateTime Function()? now,
  }) : _now = now;

  final DeveloperRepository _developerRepository;
  final ProjectRepository _projectRepository;
  final WelfareRepository _welfareRepository;
  final EquipmentRepository _equipmentRepository;
  final ActiveEventRepository _activeEventRepository;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final DateTime Function()? _now;

  /// [includeActiveEvents]가 false면 액티브 이벤트 효과를 제외한다. 이벤트는 앱 실행 중에만 이익을 주므로 오프라인 정산에서 사용한다.
  Future<ProductionFlowSummary> calculate(
    GameSessionState state, {
    bool includeActiveEvents = true,
  }) async {
    final hiredDevelopers = await _hiredDevelopers(state);
    final production = await _totalCodePerSecond(
      state,
      hiredDevelopers,
      includeActiveEvents: includeActiveEvents,
    );
    final maintenance = await _totalMaintenanceCodePerSecond(
      state,
      hiredDevelopers,
    );
    final maintainedCode = production.clamp(0, maintenance);
    final potentialIncome = await _totalPotentialIncome(state, hiredDevelopers);
    final operatingIncome = incomeFor(
      requiredCode: maintenance,
      potentialIncome: potentialIncome,
      maintainedCode: maintainedCode,
    );
    final payrollSalary = await _totalPayrollSalary(hiredDevelopers);
    final welfareExpense = await welfareExpensePerSecond(state);

    return ProductionFlowSummary(
      producedCode: production,
      maintenanceRequiredCode: maintenance,
      maintainedCode: maintainedCode,
      projectInputCode: production - maintainedCode,
      potentialIncome: potentialIncome,
      operatingIncome: operatingIncome,
      payrollSalary: payrollSalary,
      welfareExpense: welfareExpense,
    );
  }

  Future<OperatingProjectFlow> calculateOperatingProject(
    GameSessionState state,
    ProductProject project,
    int count,
    ProductionFlowSummary summary,
  ) async {
    final hiredDevelopers = await _hiredDevelopers(state);
    final maintenanceReductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    final requiredMaintenance = applyPercentReduction(
      project.maintenanceCodePerSecond * count,
      maintenanceReductionPercent,
    );
    final potentialIncome = applyPercentBonus(
      project.incomePerSecond * count,
      incomeBonusPercent,
    );
    final maintainedCode = summary.maintainedCodeFor(requiredMaintenance);
    final operatingIncome = incomeFor(
      requiredCode: requiredMaintenance,
      potentialIncome: potentialIncome,
      maintainedCode: maintainedCode,
    );
    return OperatingProjectFlow(
      requiredCode: requiredMaintenance,
      maintainedCode: maintainedCode,
      potentialIncome: potentialIncome,
      operatingIncome: operatingIncome,
    );
  }

  Future<int> welfareExpensePerSecond(GameSessionState state) async {
    if (state.activeWelfareItemIds.isEmpty) {
      return 0;
    }
    final items = await _welfareRepository.getWelfareItems();
    var total = 0;
    for (final item in items) {
      if (state.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  Future<List<Developer>> _hiredDevelopers(GameSessionState state) async {
    final result = <Developer>[];
    for (final developerId in state.hiredDeveloperIds) {
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer != null) {
        result.add(developer);
      }
    }
    return List.unmodifiable(result);
  }

  Future<int> _totalCodePerSecond(
    GameSessionState state,
    List<Developer> hiredDevelopers, {
    required bool includeActiveEvents,
  }) async {
    var total = 0;
    for (final developer in hiredDevelopers) {
      final traitAdjusted = await _developerTraitEffectCalculator
          .codePerSecondFor(developer);
      final penaltyPercent = welfareShortagePenaltyPercent(
        stress: await _developerTraitEffectCalculator.stressFor(developer),
        welfareScore: state.welfareScore,
      );
      total += applyPercentReduction(traitAdjusted, penaltyPercent);
    }
    final welfarePercent = await _totalWelfareEffectPercent(
      WelfareEffectType.developerCodePercent,
      state,
    );
    final eventPercent = includeActiveEvents
        ? await _totalActiveEventPercent(
            ActiveEventEffectType.developerCodePercent,
            state,
          )
        : 0;
    final incentivePercent = _activeDeveloperCodePercent(state);
    final welfareAdjusted = applyPercentBonus(
      total,
      welfarePercent + eventPercent,
    );
    return applyPercentBonus(welfareAdjusted, incentivePercent);
  }

  Future<int> _totalMaintenanceCodePerSecond(
    GameSessionState state,
    List<Developer> hiredDevelopers,
  ) async {
    if (state.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    var total = 0;
    for (final project in products) {
      final count = state.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      total += project.maintenanceCodePerSecond * count;
    }
    final reductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    return applyPercentReduction(total, reductionPercent);
  }

  Future<int> _totalPotentialIncome(
    GameSessionState state,
    List<Developer> hiredDevelopers,
  ) async {
    if (state.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    var potentialIncome = 0;
    for (final project in products) {
      final count = state.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      potentialIncome += project.incomePerSecond * count;
    }
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    return applyPercentBonus(potentialIncome, incomeBonusPercent);
  }

  Future<int> _totalPayrollSalary(List<Developer> hiredDevelopers) async {
    var totalSalary = 0;
    for (final developer in hiredDevelopers) {
      totalSalary += await _developerTraitEffectCalculator.salaryFor(developer);
    }
    return totalSalary;
  }

  Future<int> _totalWelfareEffectPercent(
    WelfareEffectType type,
    GameSessionState state,
  ) async {
    if (state.activeWelfareItemIds.isEmpty &&
        state.activeEquipmentItemIds.isEmpty) {
      return 0;
    }

    var total = 0;
    final welfareItems = await _welfareRepository.getWelfareItems();
    for (final item in welfareItems) {
      if (!state.activeWelfareItemIds.contains(item.id)) {
        continue;
      }
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value;
        }
      }
    }

    final equipmentItems = await _equipmentRepository.getEquipmentItems();
    for (final item in equipmentItems) {
      if (!state.activeEquipmentItemIds.contains(item.id)) {
        continue;
      }
      final level = state.equipmentLevels[item.id] ?? 1;
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value * level;
        }
      }
    }
    return total;
  }

  Future<int> _totalActiveEventPercent(
    ActiveEventEffectType type,
    GameSessionState state,
  ) async {
    if (state.activeEvents.isEmpty) {
      return 0;
    }
    final now = (_now?.call() ?? DateTime.now()).toUtc();
    var total = 0;
    for (final event in state.activeEvents.values) {
      if (event.isExpiredAt(now)) {
        continue;
      }
      final definition = await _activeEventRepository.getActiveEventById(
        event.definitionId,
      );
      if (definition == null) {
        continue;
      }
      for (final effect in definition.effects) {
        if (effect.type == type) {
          total += effect.value;
        }
      }
    }
    return total;
  }

  int _activeDeveloperCodePercent(GameSessionState state) {
    var percent = 0;
    for (final activeIncentive in state.activeIncentives.values) {
      final item = incentiveItemById(activeIncentive.id);
      if (item == null) {
        continue;
      }
      percent = max(percent, item.developerCodePercent);
    }
    return percent;
  }
}

class ProductionFlowSummary {
  const ProductionFlowSummary({
    required this.producedCode,
    required this.maintenanceRequiredCode,
    required this.maintainedCode,
    required this.projectInputCode,
    required this.potentialIncome,
    required this.operatingIncome,
    required this.payrollSalary,
    this.payrollPeriodSeconds = defaultPayrollPeriodSeconds,
    required this.welfareExpense,
  }) : assert(payrollPeriodSeconds > 0);

  const ProductionFlowSummary.empty()
    : producedCode = 0,
      maintenanceRequiredCode = 0,
      maintainedCode = 0,
      projectInputCode = 0,
      potentialIncome = 0,
      operatingIncome = 0,
      payrollSalary = 0,
      payrollPeriodSeconds = defaultPayrollPeriodSeconds,
      welfareExpense = 0;

  final int producedCode;
  final int maintenanceRequiredCode;
  final int maintainedCode;
  final int projectInputCode;
  final int potentialIncome;
  final int operatingIncome;
  final int payrollSalary;
  final int payrollPeriodSeconds;
  final int welfareExpense;

  int get payrollExpense => payrollSalary ~/ payrollPeriodSeconds;
  int get totalExpense => payrollExpense + welfareExpense;
  int get netIncomeNumerator =>
      (operatingIncome - welfareExpense) * payrollPeriodSeconds - payrollSalary;
  int get netIncome => _floorRatio(netIncomeNumerator, payrollPeriodSeconds);
  bool get hasNegativeNetIncome => netIncomeNumerator < 0;
  int get maintenanceShortageCode => maintenanceRequiredCode - maintainedCode;

  int get efficiencyPercent {
    if (maintenanceRequiredCode <= 0) {
      return 100;
    }
    return (maintainedCode * 100) ~/ maintenanceRequiredCode;
  }

  int maintainedCodeFor(int projectRequiredCode) {
    if (maintenanceRequiredCode <= 0 || projectRequiredCode <= 0) {
      return 0;
    }
    if (maintainedCode >= maintenanceRequiredCode) {
      return projectRequiredCode;
    }
    return projectRequiredCode * maintainedCode ~/ maintenanceRequiredCode;
  }
}

int _floorRatio(int numerator, int denominator) {
  if (numerator >= 0) {
    return numerator ~/ denominator;
  }
  return -((-numerator + denominator - 1) ~/ denominator);
}

class OperatingProjectFlow {
  const OperatingProjectFlow({
    required this.requiredCode,
    required this.maintainedCode,
    required this.potentialIncome,
    required this.operatingIncome,
  });

  final int requiredCode;
  final int maintainedCode;
  final int potentialIncome;
  final int operatingIncome;
}

int incomeFor({
  required int requiredCode,
  required int potentialIncome,
  required int maintainedCode,
}) {
  if (requiredCode <= 0) {
    return potentialIncome;
  }
  if (maintainedCode >= requiredCode) {
    return potentialIncome;
  }
  return potentialIncome * maintainedCode ~/ requiredCode;
}
