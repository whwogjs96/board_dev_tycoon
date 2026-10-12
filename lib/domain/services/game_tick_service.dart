import 'dart:async';

import '../repositories/game_session_repository.dart';
import 'auto_code_production_service.dart';
import 'economy_expense_settlement_service.dart';
import 'runtime_loop_service.dart';

/// Applies one game interval in the fixed production-then-expense order.
final class GameTickService implements RuntimeLoopService {
  GameTickService(
    this._autoCodeProductionService,
    this._economyExpenseSettlementService, {
    this.tickInterval = const Duration(seconds: 1),
  }) {
    if (!identical(
      _autoCodeProductionService.sessionRepository,
      _economyExpenseSettlementService.sessionRepository,
    )) {
      throw ArgumentError('자동 생산과 경제 정산은 동일한 게임 세션을 사용해야 합니다.');
    }
  }

  final AutoCodeProductionService _autoCodeProductionService;
  final EconomyExpenseSettlementService _economyExpenseSettlementService;
  final Duration tickInterval;

  Timer? _timer;
  bool _isTicking = false;
  bool _isPaused = false;
  bool _isDisposed = false;
  Completer<void>? _idleCompleter;

  @override
  bool get isRunning => _timer != null;

  bool get isDisposed =>
      _isDisposed ||
      _autoCodeProductionService.isDisposed ||
      _economyExpenseSettlementService.isDisposed;

  GameSessionRepository get sessionRepository =>
      _autoCodeProductionService.sessionRepository;

  @override
  void start() {
    if (isDisposed || _timer != null) {
      return;
    }
    _isPaused = false;
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(tick());
    });
  }

  Future<GameTickResult> tick() => settle(tickInterval);

  Future<GameTickResult> settle(Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (isDisposed || _isPaused || _isTicking || elapsedSeconds <= 0) {
      return const GameTickResult.skipped();
    }

    final idleCompleter = _beginOperation();
    try {
      final result = await sessionRepository.transact(
        (session) => applyTo(session, elapsedSeconds: elapsedSeconds),
        isCancelled: () => isDisposed,
        onCancelled: () => const GameTickResult.skipped(),
      );
      notifyCommitted(result);
      return result;
    } finally {
      _finishOperation(idleCompleter);
    }
  }

  Future<GameTickResult> applyTo(
    GameSessionTransaction session, {
    required int elapsedSeconds,
    bool includeActiveEvents = true,
  }) async {
    if (elapsedSeconds <= 0) {
      return const GameTickResult.skipped();
    }

    final productionResult = await _autoCodeProductionService.applyTo(
      session,
      elapsedSeconds: elapsedSeconds,
      includeActiveEvents: includeActiveEvents,
    );
    final expenseResult = await _economyExpenseSettlementService.applyTo(
      session,
      elapsedSeconds: elapsedSeconds,
    );
    return GameTickResult(
      productionResult: productionResult,
      expenseResult: expenseResult,
    );
  }

  void notifyCommitted(GameTickResult result) {
    _economyExpenseSettlementService.notifyCommitted(result.expenseResult);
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
    if (isDisposed) {
      return;
    }
    _isPaused = true;
    _timer?.cancel();
    _timer = null;
    await _idleCompleter?.future;
  }

  void dispose() {
    _isDisposed = true;
    _isPaused = true;
    _timer?.cancel();
    _timer = null;
  }
}

final class GameTickResult {
  const GameTickResult({
    required this.productionResult,
    required this.expenseResult,
  });

  const GameTickResult.skipped()
    : productionResult = const AutoCodeProductionResult.skipped(),
      expenseResult = const EconomyExpenseSettlementResult.skipped();

  final AutoCodeProductionResult productionResult;
  final EconomyExpenseSettlementResult expenseResult;
}
