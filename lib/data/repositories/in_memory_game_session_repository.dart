import 'dart:async';

import '../../domain/models/game_session_state.dart';
import '../../domain/repositories/game_session_repository.dart';

final class InMemoryGameSessionRepository implements GameSessionRepository {
  InMemoryGameSessionRepository({GameSessionState? initialState})
    : _currentState = initialState ?? GameSessionState();

  final StreamController<GameSessionState> _stateController =
      StreamController<GameSessionState>.broadcast(sync: true);

  GameSessionState _currentState;
  bool _isDisposed = false;

  @override
  GameSessionState get currentState => _currentState;

  @override
  Stream<GameSessionState> get stateChanges => _stateController.stream;

  @override
  void save(GameSessionState state) {
    if (_isDisposed) {
      throw StateError('폐기된 GameSessionRepository에는 상태를 저장할 수 없습니다.');
    }
    _currentState = state;
    _stateController.add(state);
  }

  @override
  Future<void> flush() async {}

  @override
  void dispose() {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _stateController.close();
  }
}
