import 'dart:async';

import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../use_cases/write_code_use_case.dart';

class AutoCodeProductionService {
  AutoCodeProductionService(
    this._gameSessionRepository,
    this._developerRepository,
    this._writeCodeUseCase, {
    this.tickInterval = const Duration(seconds: 1),
  });

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final WriteCodeUseCase _writeCodeUseCase;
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
      if (state.activeProjectId == null || state.hiredDeveloperIds.isEmpty) {
        return const AutoCodeProductionResult.skipped();
      }

      final codePerSecond = await _totalCodePerSecond();
      if (codePerSecond <= 0) {
        return const AutoCodeProductionResult.skipped();
      }

      final result = await _writeCodeUseCase.execute(amount: codePerSecond);
      return AutoCodeProductionResult(
        producedCode: codePerSecond,
        appliedCode: result.appliedCode,
        completedProject: result.isCompleted,
      );
    } finally {
      _isTicking = false;
    }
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
      total += developer.codePerSecond;
    }
    return total;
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
    required this.appliedCode,
    required this.completedProject,
  });

  const AutoCodeProductionResult.skipped()
    : producedCode = 0,
      appliedCode = 0,
      completedProject = false;

  final int producedCode;
  final int appliedCode;
  final bool completedProject;

  bool get didApplyCode => appliedCode > 0;
}
