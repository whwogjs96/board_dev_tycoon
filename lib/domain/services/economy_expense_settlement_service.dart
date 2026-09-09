import 'dart:async';

import '../repositories/game_session_repository.dart';

import 'payroll_expense_service.dart';
import 'runtime_loop_service.dart';
import 'welfare_expense_service.dart';

class EconomyExpenseSettlementService implements RuntimeLoopService {
  EconomyExpenseSettlementService(
    this._payrollExpenseService,
    this._welfareExpenseService, {
    this.tickInterval = const Duration(seconds: 1),
  }) {
    if (!identical(
      _payrollExpenseService.sessionRepository,
      _welfareExpenseService.sessionRepository,
    )) {
      throw ArgumentError('급여와 복지는 동일한 게임 세션을 사용해야 합니다.');
    }
  }

  final PayrollExpenseService _payrollExpenseService;
  final WelfareExpenseService _welfareExpenseService;
  final Duration tickInterval;

  Timer? _timer;
  bool _isSettling = false;
  bool _isPaused = false;
  bool _isDisposed = false;
  Completer<void>? _idleCompleter;

  @override
  bool get isRunning => _timer != null;
  bool get isDisposed =>
      _isDisposed ||
      _payrollExpenseService.isDisposed ||
      _welfareExpenseService.isDisposed;
  GameSessionRepository get sessionRepository =>
      _payrollExpenseService.sessionRepository;

  @override
  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _isPaused = false;
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(settle(tickInterval));
    });
  }

  Future<EconomyExpenseSettlementResult> settle(Duration elapsed) async {
    if (_isDisposed || _isPaused || _isSettling || elapsed.inSeconds <= 0) {
      return const EconomyExpenseSettlementResult.skipped();
    }

    final idleCompleter = _beginOperation();
    try {
      final result = await sessionRepository.transact(
        (session) => applyTo(session, elapsedSeconds: elapsed.inSeconds),
        isCancelled: () => isDisposed,
        onCancelled: () => const EconomyExpenseSettlementResult.skipped(),
      );
      notifyCommitted(result);
      return result;
    } finally {
      _finishOperation(idleCompleter);
    }
  }

  Completer<void> _beginOperation() {
    _isSettling = true;
    final completer = Completer<void>();
    _idleCompleter = completer;
    return completer;
  }

  void _finishOperation(Completer<void> completer) {
    _isSettling = false;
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

  Future<EconomyExpenseSettlementResult> applyTo(
    GameSessionTransaction session, {
    required int elapsedSeconds,
  }) async {
    if (elapsedSeconds <= 0) {
      return const EconomyExpenseSettlementResult.skipped();
    }

    final payrollExpense = await _payrollExpenseService.expenseForState(
      session.currentState,
      Duration(seconds: elapsedSeconds),
    );
    final welfareResult = await _welfareExpenseService.applyTo(
      session,
      elapsedSeconds: elapsedSeconds,
      reserveMoney: payrollExpense,
    );
    final payrollResult = await _payrollExpenseService.applyTo(
      session,
      elapsedSeconds: elapsedSeconds,
    );
    return EconomyExpenseSettlementResult(
      payrollResult: payrollResult,
      welfareResult: welfareResult,
    );
  }

  void notifyCommitted(EconomyExpenseSettlementResult result) {
    _welfareExpenseService.notifyCommitted(result.welfareResult);
  }

  void dispose() {
    _isDisposed = true;
    _isPaused = true;
    _timer?.cancel();
    _timer = null;
  }
}

class EconomyExpenseSettlementResult {
  const EconomyExpenseSettlementResult({
    required this.payrollResult,
    required this.welfareResult,
  });

  const EconomyExpenseSettlementResult.skipped()
    : payrollResult = const PayrollExpenseResult.skipped(),
      welfareResult = const WelfareExpenseResult.skipped();

  final PayrollExpenseResult payrollResult;
  final WelfareExpenseResult welfareResult;
}
