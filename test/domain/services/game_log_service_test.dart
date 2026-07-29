import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_log_entry.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/services/game_log_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameLogService', () {
    test('새 로그를 가장 앞에 추가한다', () {
      var now = DateTime.utc(2026, 7, 29, 10);
      final repository = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          gameLogs: [
            GameLogEntry(
              id: 'old',
              category: GameLogCategory.system,
              title: '기존 로그',
              message: '이전 기록입니다.',
              createdAt: DateTime.utc(2026, 7, 29, 9),
            ),
          ],
        ),
      );
      final service = GameLogService(repository, now: () => now);

      service.add(
        category: GameLogCategory.project,
        title: '프로젝트 시작',
        message: '새 프로젝트를 시작했습니다.',
      );

      final logs = repository.currentState.gameLogs;
      expect(logs, hasLength(2));
      expect(logs.first.category, GameLogCategory.project);
      expect(logs.first.title, '프로젝트 시작');
      expect(logs.first.createdAt, now);
      expect(logs.last.id, 'old');
    });

    test('최대 개수를 넘으면 오래된 로그를 제거한다', () {
      var index = 0;
      final repository = InMemoryGameSessionRepository();
      final service = GameLogService(
        repository,
        maxEntries: 2,
        now: () => DateTime.utc(2026, 7, 29, 10, 0, index++),
      );

      service.add(
        category: GameLogCategory.system,
        title: '첫 로그',
        message: '첫 번째 기록입니다.',
      );
      service.add(
        category: GameLogCategory.system,
        title: '둘째 로그',
        message: '두 번째 기록입니다.',
      );
      service.add(
        category: GameLogCategory.system,
        title: '셋째 로그',
        message: '세 번째 기록입니다.',
      );

      final logs = repository.currentState.gameLogs;
      expect(logs.map((log) => log.title), ['셋째 로그', '둘째 로그']);
    });
  });
}
