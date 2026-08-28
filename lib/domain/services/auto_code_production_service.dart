import 'dart:async';
import 'dart:math';

import '../models/active_event_effect.dart';
import '../models/active_incentive.dart';
import '../models/developer.dart';
import '../models/game_session_state.dart';
import '../models/welfare_effect.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';
import 'developer_trait_effect_calculator.dart';
import 'active_event_effect_calculator.dart';
import 'production_flow_calculator.dart';
import 'welfare_effect_calculator.dart';
import '../use_cases/incentive_use_case.dart';
import '../use_cases/write_code_use_case.dart';

class AutoCodeProductionService {
  AutoCodeProductionService(
    this._gameSessionRepository,
    this._developerRepository,
    this._projectRepository,
    this._writeCodeUseCase, {
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    ActiveEventEffectCalculator activeEventEffectCalculator =
        const NoActiveEventEffectCalculator(),
    ProductionFlowCalculator? productionFlowCalculator,
    this.tickInterval = const Duration(seconds: 1),
  }) : _welfareEffectCalculator = welfareEffectCalculator,
       _developerTraitEffectCalculator = developerTraitEffectCalculator,
       _activeEventEffectCalculator = activeEventEffectCalculator,
       _productionFlowCalculator = productionFlowCalculator;

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final ProjectRepository _projectRepository;
  final WriteCodeUseCase _writeCodeUseCase;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final ActiveEventEffectCalculator _activeEventEffectCalculator;
  final ProductionFlowCalculator? _productionFlowCalculator;
  final Duration tickInterval;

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

  Future<AutoCodeProductionResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const AutoCodeProductionResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty) {
        return const AutoCodeProductionResult.skipped();
      }

      return _apply(elapsedSeconds: tickInterval.inSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<AutoCodeProductionResult> settle(Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || _isTicking || elapsedSeconds <= 0) {
      return const AutoCodeProductionResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty) {
        return const AutoCodeProductionResult.skipped();
      }

      return _apply(elapsedSeconds: elapsedSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<AutoCodeProductionResult> _apply({required int elapsedSeconds}) async {
    final state = _gameSessionRepository.currentState;
    final flow = await _calculateFlow(state);
    final codePerSecond = flow.producedCode;
    if (codePerSecond <= 0 || elapsedSeconds <= 0) {
      return const AutoCodeProductionResult.skipped();
    }

    final totalProducedCode = codePerSecond * elapsedSeconds;
    final totalRequiredCode = flow.maintenanceRequiredCode * elapsedSeconds;
    final totalPotentialIncome = flow.potentialIncome * elapsedSeconds;
    final totalMaintainedCode = totalProducedCode.clamp(0, totalRequiredCode);
    final totalRemainingCode = totalProducedCode - totalMaintainedCode;
    final income = incomeFor(
      requiredCode: totalRequiredCode,
      potentialIncome: totalPotentialIncome,
      maintainedCode: totalMaintainedCode,
    );

    var appliedCode = 0;
    var completedProject = false;
    if (totalRemainingCode > 0 && state.activeProjectId != null) {
      final result = await _writeCodeUseCase.execute(
        amount: totalRemainingCode,
      );
      appliedCode = result.appliedCode;
      completedProject = result.isCompleted;
    }

    if (income > 0) {
      final latestState = _gameSessionRepository.currentState;
      final activeIncentives = _decreaseActiveIncentives(
        latestState,
        elapsedSeconds,
      );
      _gameSessionRepository.save(
        latestState.copyWith(
          money: latestState.money + income,
          activeIncentives: activeIncentives,
        ),
      );
    } else {
      final latestState = _gameSessionRepository.currentState;
      final activeIncentives = _decreaseActiveIncentives(
        latestState,
        elapsedSeconds,
      );
      if (!_sameActiveIncentives(
        activeIncentives,
        latestState.activeIncentives,
      )) {
        _gameSessionRepository.save(
          latestState.copyWith(activeIncentives: activeIncentives),
        );
      }
    }

    return AutoCodeProductionResult(
      producedCode: totalProducedCode,
      maintenanceRequiredCode: totalRequiredCode,
      maintainedCode: totalMaintainedCode,
      operatingIncome: income,
      appliedCode: appliedCode,
      completedProject: completedProject,
    );
  }

  Future<ProductionFlowSummary> _calculateFlow(GameSessionState state) async {
    final calculator = _productionFlowCalculator;
    if (calculator != null) {
      return calculator.calculate(state);
    }
    final codePerSecond = await _totalCodePerSecond();
    final maintenance = await _calculateMaintenance(state);
    final maintainedCode = codePerSecond.clamp(0, maintenance.requiredCode);
    return ProductionFlowSummary(
      producedCode: codePerSecond,
      maintenanceRequiredCode: maintenance.requiredCode,
      maintainedCode: maintainedCode,
      projectInputCode: codePerSecond - maintainedCode,
      potentialIncome: maintenance.potentialIncome,
      operatingIncome: incomeFor(
        requiredCode: maintenance.requiredCode,
        potentialIncome: maintenance.potentialIncome,
        maintainedCode: maintainedCode,
      ),
      payrollExpense: 0,
      welfareExpense: 0,
    );
  }

  Map<String, ActiveIncentive> _decreaseActiveIncentives(
    GameSessionState state,
    int elapsedSeconds,
  ) {
    if (state.activeIncentives.isEmpty || elapsedSeconds <= 0) {
      return state.activeIncentives;
    }
    final result = <String, ActiveIncentive>{};
    for (final entry in state.activeIncentives.entries) {
      final remainingSeconds = entry.value.remainingSeconds - elapsedSeconds;
      if (remainingSeconds > 0) {
        result[entry.key] = entry.value.copyWith(
          remainingSeconds: remainingSeconds,
        );
      }
    }
    return Map.unmodifiable(result);
  }

  bool _sameActiveIncentives(
    Map<String, ActiveIncentive> a,
    Map<String, ActiveIncentive> b,
  ) {
    if (a.length != b.length) {
      return false;
    }
    for (final entry in a.entries) {
      if (b[entry.key]?.remainingSeconds != entry.value.remainingSeconds) {
        return false;
      }
    }
    return true;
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

  Future<int> _totalCodePerSecond() async {
    final state = _gameSessionRepository.currentState;
    var total = 0;

    for (final developerId in state.hiredDeveloperIds) {
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      total += await _developerTraitEffectCalculator.codePerSecondFor(
        developer,
      );
    }
    final bonusPercent = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.developerCodePercent,
    );
    final eventBonusPercent = await _activeEventEffectCalculator.totalPercent(
      ActiveEventEffectType.developerCodePercent,
    );
    final welfareAdjusted = applyPercentBonus(
      total,
      bonusPercent + eventBonusPercent,
    );
    return applyPercentBonus(
      welfareAdjusted,
      _activeDeveloperCodePercent(state),
    );
  }

  Future<_MaintenanceSummary> _calculateMaintenance(
    GameSessionState state,
  ) async {
    if (state.runningProductCounts.isEmpty) {
      return const _MaintenanceSummary.empty();
    }

    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(state);
    var requiredCode = 0;
    var potentialIncome = 0;

    for (final project in products) {
      final count = state.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      requiredCode += project.maintenanceCodePerSecond * count;
      potentialIncome += project.incomePerSecond * count;
    }
    final maintenanceReductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    requiredCode = applyPercentReduction(
      requiredCode,
      maintenanceReductionPercent,
    );
    potentialIncome = applyPercentBonus(potentialIncome, incomeBonusPercent);

    return _MaintenanceSummary(
      requiredCode: requiredCode,
      potentialIncome: potentialIncome,
    );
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
    return result;
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

class AutoCodeProductionResult {
  const AutoCodeProductionResult({
    required this.producedCode,
    required this.maintenanceRequiredCode,
    required this.maintainedCode,
    required this.operatingIncome,
    required this.appliedCode,
    required this.completedProject,
  });

  const AutoCodeProductionResult.skipped()
    : producedCode = 0,
      maintenanceRequiredCode = 0,
      maintainedCode = 0,
      operatingIncome = 0,
      appliedCode = 0,
      completedProject = false;

  final int producedCode;
  final int maintenanceRequiredCode;
  final int maintainedCode;
  final int operatingIncome;
  final int appliedCode;
  final bool completedProject;

  bool get didApplyCode => appliedCode > 0;
  int get maintenanceShortageCode => maintenanceRequiredCode - maintainedCode;
}

class _MaintenanceSummary {
  const _MaintenanceSummary({
    required this.requiredCode,
    required this.potentialIncome,
  });

  const _MaintenanceSummary.empty() : requiredCode = 0, potentialIncome = 0;

  final int requiredCode;
  final int potentialIncome;
}
