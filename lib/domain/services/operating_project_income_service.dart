import 'dart:async';

import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';

class OperatingProjectIncomeService {
  OperatingProjectIncomeService(
    this._gameSessionRepository,
    this._projectRepository, {
    this.tickInterval = const Duration(seconds: 1),
  });

  final GameSessionRepository _gameSessionRepository;
  final ProjectRepository _projectRepository;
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

  Future<OperatingProjectIncomeResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const OperatingProjectIncomeResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.runningProductCounts.isEmpty) {
        return const OperatingProjectIncomeResult.skipped();
      }

      final products = await _projectRepository.getProductProjects();
      var income = 0;
      for (final project in products) {
        final count = state.runningProductCount(project.id);
        if (count <= 0) {
          continue;
        }
        income += project.incomePerSecond * count;
      }

      if (income <= 0) {
        return const OperatingProjectIncomeResult.skipped();
      }

      final latestState = _gameSessionRepository.currentState;
      _gameSessionRepository.save(
        latestState.copyWith(money: latestState.money + income),
      );
      return OperatingProjectIncomeResult(income: income);
    } finally {
      _isTicking = false;
    }
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

class OperatingProjectIncomeResult {
  const OperatingProjectIncomeResult({required this.income});

  const OperatingProjectIncomeResult.skipped() : income = 0;

  final int income;

  bool get didApplyIncome => income > 0;
}
