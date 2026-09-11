import 'dart:async';

import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/data/repositories/persistent_game_session_repository.dart';
import 'package:board_dev_tycoon/data/services/local_save_service.dart';
import 'package:board_dev_tycoon/data/services/string_key_value_store.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/repositories/game_session_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PersistentGameSessionRepository', () {
    test('버전 충돌 결과는 디스크에 기록하지 않고 재계산 결과만 저장한다', () async {
      final context = _TestContext();
      await context.repository.initialize();
      context.repository.save(GameSessionState(money: 1000));
      final staleRevision = context.repository.revision;
      final entered = Completer<void>();
      final release = Completer<void>();
      var calls = 0;
      final pending = context.repository.transact((draft) async {
        draft.save(
          draft.currentState.copyWith(money: draft.currentState.money - 100),
        );
        if (calls++ == 0) {
          entered.complete();
          await release.future;
        }
      });
      await entered.future;
      context.repository.save(GameSessionState(money: 1500));
      expect(
        context.repository.saveIfCurrent(
          expectedRevision: staleRevision,
          nextState: GameSessionState(money: 0),
        ),
        isFalse,
      );
      release.complete();
      await pending;
      await context.repository.flush();
      expect(calls, 2);
      expect((await context.localSaveService.load())!.money, 1400);
      expect(context.store.writeCount, 1);
      context.dispose();
    });
    test('잘못된 저장 데이터 복원 실패 시 원본을 보존하고 저장을 차단한다', () async {
      final context = _TestContext();
      context.store.values[LocalSaveService.saveKey] = 'invalid json';
      await expectLater(context.repository.initialize(), throwsFormatException);
      expect(
        () => context.repository.save(GameSessionState()),
        throwsStateError,
      );
      await context.repository.flush();
      expect(context.store.values[LocalSaveService.saveKey], 'invalid json');
      expect(context.store.writeCount, 0);
      context.dispose();
    });
    test('복원 전과 복원 중 저장을 차단하고 원본을 복원한다', () async {
      final context = _TestContext();
      final saved = GameSaveDto.fromDomain(
        GameSessionState(money: 750),
        savedAt: DateTime.utc(2026),
      );
      await context.localSaveService.save(saved);
      final raw = context.store.values[LocalSaveService.saveKey];
      final pending = Completer<String?>();
      context.store.pendingRead = pending.future;
      expect(
        () => context.repository.save(GameSessionState()),
        throwsStateError,
      );
      final first = context.repository.initialize();
      final second = context.repository.initialize();
      expect(identical(first, second), isTrue);
      expect(
        () => context.repository.save(GameSessionState()),
        throwsStateError,
      );
      pending.complete(raw);
      await first;
      expect(context.repository.currentState.money, 750);
      expect(context.store.writeCount, 1);
      context.dispose();
    });

    test('정산 중 저장은 보류하고 완료 시 한 번만 기록한다', () async {
      final context = _TestContext();
      await context.repository.initialize(deferPersistence: true);
      context.repository.save(GameSessionState(money: 500));
      await context.repository.flush();
      expect(context.store.writeCount, 0);
      await context.repository.completeStartupRestore();
      expect(context.store.writeCount, 1);
      expect((await context.localSaveService.load())!.money, 500);
      context.dispose();
    });

    test('실패한 정산을 폐기하면 중간 상태를 저장하지 않는다', () async {
      final context = _TestContext();
      await context.repository.initialize(deferPersistence: true);
      context.repository.save(GameSessionState(money: 500));
      context.dispose();
      await context.repository.flush();
      expect(context.store.writeCount, 0);
    });

    test('시간 초과 후 도착한 복원 결과는 새 세션을 변경하지 않는다', () async {
      final store = _FakeStringKeyValueStore();
      final pending = Completer<String?>();
      store.pendingRead = pending.future;
      final repository = PersistentGameSessionRepository(
        LocalSaveService(store),
        restoreTimeout: const Duration(milliseconds: 1),
      );
      await expectLater(
        repository.initialize(),
        throwsA(isA<TimeoutException>()),
      );
      expect(() => repository.save(GameSessionState()), throwsStateError);
      repository.dispose();
      pending.complete(null);
      await Future<void>.delayed(Duration.zero);
      expect(store.writeCount, 0);
    });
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
            productCompletionCounts: const {'todo_saas': 5},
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
      expect(restored.productCompletionCount('todo_saas'), 5);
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

    test('체크포인트는 상태 버전을 바꾸지 않고 지정한 저장 시각을 기록한다', () async {
      final context = _TestContext();
      await context.repository.initialize();
      context.repository.save(GameSessionState(money: 300));
      await context.repository.flush();
      final revision = context.repository.revision;
      final checkpointAt = DateTime.utc(2026, 9, 9, 12, 30);

      await context.repository.checkpoint(savedAt: checkpointAt);

      final saved = await context.localSaveService.load();
      expect(saved!.money, 300);
      expect(saved.lastSavedAt, checkpointAt);
      expect(context.repository.revision, revision);
      expect(context.store.writeCount, 2);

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
  Future<String?>? pendingRead;

  @override
  Future<String?> getString(String key) async =>
      pendingRead == null ? values[key] : await pendingRead;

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
