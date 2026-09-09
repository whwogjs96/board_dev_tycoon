import 'dart:async';

import '../models/game_session_state.dart';

abstract interface class GameSessionRepository {
  GameSessionState get currentState;

  int get revision;

  bool get isDisposed;

  bool saveIfCurrent({
    required int expectedRevision,
    required GameSessionState nextState,
  });

  Stream<GameSessionState> get stateChanges;

  void save(GameSessionState state);

  Future<void> checkpoint({DateTime? savedAt});

  Future<void> flush();

  void dispose();
}

/// A calculation may be retried. Only stage state here; emit effects after commit.
class GameSessionTransaction {
  GameSessionTransaction(GameSessionState state) : _currentState = state;

  GameSessionState _currentState;
  GameSessionState get currentState => _currentState;
  bool _changed = false;

  void save(GameSessionState state) {
    _currentState = state;
    _changed = true;
  }
}

class GameSessionConflictException implements Exception {
  const GameSessionConflictException();

  @override
  String toString() => '게임 상태가 계속 변경되어 작업을 완료하지 못했습니다. 다시 시도해 주세요.';
}

extension GameSessionTransactions on GameSessionRepository {
  Future<T> transact<T>(
    FutureOr<T> Function(GameSessionTransaction session) calculate, {
    bool Function()? isCancelled,
    T Function()? onCancelled,
  }) async {
    for (var attempt = 0; attempt < 32; attempt++) {
      if ((isDisposed || (isCancelled?.call() ?? false)) &&
          onCancelled != null) {
        return onCancelled();
      }
      _ensureActive(isCancelled);
      final expectedRevision = revision;
      final session = GameSessionTransaction(currentState);
      final result = await calculate(session);
      if ((isDisposed || (isCancelled?.call() ?? false)) &&
          onCancelled != null) {
        return onCancelled();
      }
      _ensureActive(isCancelled);
      if (revision != expectedRevision) {
        await Future<void>.delayed(Duration.zero);
        continue;
      }
      if (!session._changed ||
          saveIfCurrent(
            expectedRevision: expectedRevision,
            nextState: session.currentState,
          )) {
        return result;
      }
    }
    throw const GameSessionConflictException();
  }

  T transactSync<T>(T Function(GameSessionTransaction session) calculate) {
    _ensureActive(null);
    final expectedRevision = revision;
    final session = GameSessionTransaction(currentState);
    final result = calculate(session);
    if (revision != expectedRevision ||
        (session._changed &&
            !saveIfCurrent(
              expectedRevision: expectedRevision,
              nextState: session.currentState,
            ))) {
      throw const GameSessionConflictException();
    }
    return result;
  }

  void _ensureActive(bool Function()? isCancelled) {
    if (isDisposed || (isCancelled?.call() ?? false)) {
      throw StateError('종료된 게임 작업은 반영할 수 없습니다.');
    }
  }
}
