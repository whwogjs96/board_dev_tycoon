import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/data/repositories/persistent_game_session_repository.dart';
import 'package:board_dev_tycoon/data/services/local_save_service.dart';
import 'package:board_dev_tycoon/data/services/string_key_value_store.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PersistentGameSessionRepository', () {
    test('저장 데이터가 없으면 초기 상태로 시작한다', () async {
      final context = _TestContext();

      await context.repository.initialize();

      expect(context.repository.currentState.money, 0);
      expect(context.repository.currentState.activeProjectId, isNull);

      context.dispose();
    });

    test('초기화할 때 저장된 세션을 복원한다', () async {
      final context = _TestContext();
      await context.localSaveService.save(
        GameSaveDto.fromDomain(
          GameSessionState(
            money: 750,
            welfareScore: 8,
            activeProjectId: 'internal_admin_page',
            projectProgress: const {'internal_admin_page': 80},
            outsourceCompletionCounts: const {'landing_page': 2},
            runningProductCounts: const {'todo_saas': 3},
            hiredDeveloperIds: const {'kim_minjun'},
          ),
          savedAt: DateTime.utc(2026, 6, 23),
        ),
      );

      final restoredState = expectLater(
        context.repository.stateChanges,
        emits(isA<GameSessionState>()),
      );
      await context.repository.initialize();
      await restoredState;

      final restored = context.repository.currentState;
      expect(restored.money, 750);
      expect(restored.welfareScore, 8);
      expect(restored.activeProjectId, 'internal_admin_page');
      expect(restored.progressFor('internal_admin_page'), 80);
      expect(restored.outsourceCompletionCount('landing_page'), 2);
      expect(restored.runningProductCount('todo_saas'), 3);
      expect(restored.hiredDeveloperIds, {'kim_minjun'});
      expect(context.repository.lastRestoredSavedAt, DateTime.utc(2026, 6, 23));

      context.dispose();
    });

    test('세션 변경을 자동으로 저장한다', () async {
      final context = _TestContext();
      await context.repository.initialize();

      context.repository.save(
        GameSessionState(
          money: 300,
          welfareScore: 4,
          outsourceCompletionCounts: const {'landing_page': 1},
          hiredDeveloperIds: const {'kim_minjun'},
        ),
      );
      await context.repository.flush();

      final saved = await context.localSaveService.load();
      expect(saved, isNotNull);
      expect(saved!.money, 300);
      expect(saved.welfareScore, 4);
      expect(saved.outsourceCompletionCounts['landing_page'], 1);
      expect(saved.hiredDeveloperIds, {'kim_minjun'});
      expect(saved.lastSavedAt, DateTime.utc(2026, 6, 23, 15));

      context.dispose();
    });

    test('연속 변경 시 마지막 상태가 최종 저장된다', () async {
      final context = _TestContext();
      await context.repository.initialize();

      context.repository.save(GameSessionState(money: 100));
      context.repository.save(GameSessionState(money: 200));
      context.repository.save(GameSessionState(money: 300));
      await context.repository.flush();

      final saved = await context.localSaveService.load();
      expect(saved!.money, 300);
      expect(context.store.writeCount, 1);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext() {
    localSaveService = LocalSaveService(store);
    repository = PersistentGameSessionRepository(
      localSaveService,
      now: () => DateTime.utc(2026, 6, 23, 15),
    );
  }

  final _FakeStringKeyValueStore store = _FakeStringKeyValueStore();
  late final LocalSaveService localSaveService;
  late final PersistentGameSessionRepository repository;

  void dispose() => repository.dispose();
}

final class _FakeStringKeyValueStore implements StringKeyValueStore {
  final Map<String, String> values = {};
  int writeCount = 0;

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    writeCount += 1;
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}
