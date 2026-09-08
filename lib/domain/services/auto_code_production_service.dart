import 'dart:async';

import '../models/active_incentive.dart';
import '../models/game_session_state.dart';
import '../repositories/game_session_repository.dart';
import 'production_flow_calculator.dart';
import '../use_cases/write_code_use_case.dart';

class AutoCodeProductionService {
  AutoCodeProductionService(
    this._gameSessionRepository,
    this._writeCodeUseCase, {
    required ProductionFlowCalculator productionFlowCalculator,
    this.tickInterval = const Duration(seconds: 1),
  }) : _productionFlowCalculator = productionFlowCalculator;

  final GameSessionRepository _gameSessionRepository;
  final WriteCodeUseCase _writeCodeUseCase;
  final ProductionFlowCalculator _productionFlowCalculator;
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

      return await _apply(elapsedSeconds: tickInterval.inSeconds);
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

      return await _apply(elapsedSeconds: elapsedSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<AutoCodeProductionResult> _apply({
    required int elapsedSeconds,
  }) => _gameSessionRepository.transact(
    (session) async {
      final state = session.currentState;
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
        final result = await _writeCodeUseCase.applyTo(
          session,
          amount: totalRemainingCode,
        );
        appliedCode = result.appliedCode;
        completedProject = result.isCompleted;
      }

      if (income > 0) {
        final latestState = session.currentState;
        final activeIncentives = _decreaseActiveIncentives(
          latestState,
          elapsedSeconds,
        );
        session.save(
          latestState.copyWith(
            money: latestState.money + income,
            activeIncentives: activeIncentives,
          ),
        );
      } else {
        final latestState = session.currentState;
        final activeIncentives = _decreaseActiveIncentives(
          latestState,
          elapsedSeconds,
        );
        if (!_sameActiveIncentives(
          activeIncentives,
          latestState.activeIncentives,
        )) {
          session.save(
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
    },
    isCancelled: () => _isDisposed,
    onCancelled: () => const AutoCodeProductionResult.skipped(),
  );

  Future<ProductionFlowSummary> _calculateFlow(GameSessionState state) async {
    return _productionFlowCalculator.calculate(state);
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
