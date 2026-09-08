import 'dart:async';

import '../repositories/game_session_repository.dart';
import 'production_flow_calculator.dart';

class OperatingProjectIncomeService {
  OperatingProjectIncomeService(
    this._gameSessionRepository,
    this._productionFlowCalculator, {
    this.tickInterval = const Duration(seconds: 1),
  });

  final GameSessionRepository _gameSessionRepository;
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

  Future<OperatingProjectIncomeResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const OperatingProjectIncomeResult.skipped();
    }

    _isTicking = true;
    try {
      return await _gameSessionRepository.transact(
        (session) async {
          final state = session.currentState;
          if (state.runningProductCounts.isEmpty) {
            return const OperatingProjectIncomeResult.skipped();
          }

          final flow = await _productionFlowCalculator.calculate(state);
          final income = flow.operatingIncome;

          if (income <= 0) {
            return const OperatingProjectIncomeResult.skipped();
          }

          session.save(state.copyWith(money: state.money + income));
          return OperatingProjectIncomeResult(income: income);
        },
        isCancelled: () => _isDisposed,
        onCancelled: () => const OperatingProjectIncomeResult.skipped(),
      );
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
