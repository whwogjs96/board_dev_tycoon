import '../models/game_log_entry.dart';
import '../repositories/game_session_repository.dart';

class GameLogService {
  GameLogService(
    this._gameSessionRepository, {
    DateTime Function()? now,
    this.maxEntries = 50,
  }) : _now = now ?? DateTime.now {
    if (maxEntries <= 0) {
      throw ArgumentError.value(
        maxEntries,
        'maxEntries',
        '최대 로그 수는 0보다 커야 합니다.',
      );
    }
  }

  final GameSessionRepository _gameSessionRepository;
  final DateTime Function() _now;
  final int maxEntries;

  void add({
    required GameLogCategory category,
    required String title,
    required String message,
  }) => _gameSessionRepository.transactSync((session) {
    final state = session.currentState;
    final now = _now().toUtc();
    final entry = GameLogEntry(
      id: '${now.microsecondsSinceEpoch}_${state.gameLogs.length}',
      category: category,
      title: title,
      message: message,
      createdAt: now,
    );
    final logs = [
      entry,
      ...state.gameLogs,
    ].take(maxEntries).toList(growable: false);
    session.save(state.copyWith(gameLogs: logs));
  });
}
