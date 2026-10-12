import 'dart:async';

import '../models/active_incentive.dart';
import '../models/game_session_state.dart';
import '../repositories/game_session_repository.dart';
import 'production_flow_calculator.dart';
import 'runtime_loop_service.dart';
import '../use_cases/write_code_use_case.dart';

class AutoCodeProductionService implements RuntimeLoopService {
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
  bool _isPaused = false;
  bool _isDisposed = false;
  Completer<void>? _idleCompleter;

  @override
  bool get isRunning => _timer != null;
  bool get isDisposed => _isDisposed;
  GameSessionRepository get sessionRepository => _gameSessionRepository;

  @override
  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _isPaused = false;
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(tick());
    });
  }

  Future<AutoCodeProductionResult> tick() async {
    if (_isDisposed || _isPaused || _isTicking) {
      return const AutoCodeProductionResult.skipped();
    }

    final idleCompleter = _beginOperation();
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty && state.activeIncentives.isEmpty) {
        return const AutoCodeProductionResult.skipped();
      }

      return await _apply(elapsedSeconds: tickInterval.inSeconds);
    } finally {
      _finishOperation(idleCompleter);
    }
  }

  Future<AutoCodeProductionResult> settle(Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || _isTicking || elapsedSeconds <= 0) {
      return const AutoCodeProductionResult.skipped();
    }

    final idleCompleter = _beginOperation();
    try {
      final state = _gameSessionRepository.currentState;
      if (state.hiredDeveloperIds.isEmpty && state.activeIncentives.isEmpty) {
        return const AutoCodeProductionResult.skipped();
      }

      return await _apply(elapsedSeconds: elapsedSeconds);
    } finally {
      _finishOperation(idleCompleter);
    }
  }

  Completer<void> _beginOperation() {
    _isTicking = true;
    final completer = Completer<void>();
    _idleCompleter = completer;
    return completer;
  }

  void _finishOperation(Completer<void> completer) {
    _isTicking = false;
    if (identical(_idleCompleter, completer)) {
      _idleCompleter = null;
    }
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  @override
  Future<void> pause() async {
    if (_isDisposed) {
      return;
    }
    _isPaused = true;
    _timer?.cancel();
    _timer = null;
    await _idleCompleter?.future;
  }

  Future<AutoCodeProductionResult> _apply({required int elapsedSeconds}) =>
      _gameSessionRepository.transact(
        (session) => applyTo(session, elapsedSeconds: elapsedSeconds),
        isCancelled: () => _isDisposed,
        onCancelled: () => const AutoCodeProductionResult.skipped(),
      );

  Future<AutoCodeProductionResult> applyTo(
    GameSessionTransaction session, {
    required int elapsedSeconds,
    bool includeActiveEvents = true,
  }) async {
    if (elapsedSeconds <= 0) {
      return const AutoCodeProductionResult.skipped();
    }

    var remainingSeconds = elapsedSeconds;
    var result = const AutoCodeProductionResult.skipped();
    while (remainingSeconds > 0) {
      final segmentSeconds = _nextSegmentSeconds(
        session.currentState,
        remainingSeconds,
      );
      final segmentResult = await _applySegment(
        session,
        elapsedSeconds: segmentSeconds,
        includeActiveEvents: includeActiveEvents,
      );
      result = result._merge(segmentResult);
      remainingSeconds -= segmentSeconds;
    }
    return result;
  }

  Future<AutoCodeProductionResult> _applySegment(
    GameSessionTransaction session, {
    required int elapsedSeconds,
    required bool includeActiveEvents,
  }) async {
    final state = session.currentState;
    final flow = await _productionFlowCalculator.calculate(
      state,
      includeActiveEvents: includeActiveEvents,
    );
    final codePerSecond = flow.producedCode;
    final activeIncentives = _decreaseActiveIncentives(state, elapsedSeconds);
    if (codePerSecond <= 0) {
      if (!_sameActiveIncentives(activeIncentives, state.activeIncentives)) {
        session.save(state.copyWith(activeIncentives: activeIncentives));
      }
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

    final latestState = session.currentState;
    if (income > 0 ||
        !_sameActiveIncentives(
          activeIncentives,
          latestState.activeIncentives,
        )) {
      session.save(
        latestState.copyWith(
          money: latestState.money + income,
          activeIncentives: activeIncentives,
        ),
      );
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

  int _nextSegmentSeconds(GameSessionState state, int remainingSeconds) {
    var segmentSeconds = remainingSeconds;
    for (final incentive in state.activeIncentives.values) {
      if (incentive.remainingSeconds < segmentSeconds) {
        segmentSeconds = incentive.remainingSeconds;
      }
    }
    return segmentSeconds;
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
    _isPaused = true;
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

  AutoCodeProductionResult _merge(AutoCodeProductionResult other) {
    return AutoCodeProductionResult(
      producedCode: producedCode + other.producedCode,
      maintenanceRequiredCode:
          maintenanceRequiredCode + other.maintenanceRequiredCode,
      maintainedCode: maintainedCode + other.maintainedCode,
      operatingIncome: operatingIncome + other.operatingIncome,
      appliedCode: appliedCode + other.appliedCode,
      completedProject: completedProject || other.completedProject,
    );
  }
}
