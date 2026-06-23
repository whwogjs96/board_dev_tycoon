import '../models/game_session_state.dart';

abstract interface class GameSessionRepository {
  GameSessionState get currentState;

  Stream<GameSessionState> get stateChanges;

  void save(GameSessionState state);

  Future<void> flush();

  void dispose();
}
