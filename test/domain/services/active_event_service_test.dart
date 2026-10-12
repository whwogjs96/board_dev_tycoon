import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/active_event_effect.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/services/active_event_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/active_event_spawn_service.dart';
import 'package:board_dev_tycoon/domain/use_cases/active_event_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActiveEventSpawnService', () {
    test('최근 클릭 조건을 만족하면 대기 이벤트를 생성한다', () async {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          activePlayStats: ActivePlayStats(
            recentClickTimes: List.filled(activePlayRequiredClicks, now),
          ),
        ),
      );
      final service = ActiveEventSpawnService(
        session,
        const _FakeActiveEventRepository([_recentClickEvent]),
        baseChancePercent: 0,
        activeChancePercent: 100,
        now: () => now,
      );

      final result = await service.tick();

      expect(result.status, ActiveEventSpawnStatus.spawned);
      expect(session.currentState.pendingActiveEvent?.definitionId, 'flow');
      expect(
        session.currentState.pendingActiveEvent?.expiresAt,
        now.add(const Duration(seconds: 20)),
      );

      service.dispose();
      session.dispose();
    });

    test('만료된 대기 이벤트와 활성 이벤트를 정리한다', () async {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          pendingActiveEvent: PendingActiveEvent(
            definitionId: 'flow',
            createdAt: now.subtract(const Duration(seconds: 30)),
            expiresAt: now.subtract(const Duration(seconds: 1)),
          ),
          activeEvents: {
            'flow': ActiveEvent(
              definitionId: 'flow',
              startedAt: now.subtract(const Duration(minutes: 2)),
              endsAt: now.subtract(const Duration(seconds: 1)),
            ),
          },
        ),
      );
      final service = ActiveEventSpawnService(
        session,
        const _FakeActiveEventRepository([_recentClickEvent]),
        baseChancePercent: 0,
        activeChancePercent: 0,
        now: () => now,
      );

      await service.tick();

      expect(session.currentState.pendingActiveEvent, isNull);
      expect(session.currentState.activeEvents, isEmpty);

      service.dispose();
      session.dispose();
    });

    test('일시정지 중에는 이벤트 틱을 실행하지 않고 다시 시작할 수 있다', () async {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          activePlayStats: ActivePlayStats(
            recentClickTimes: List.filled(activePlayRequiredClicks, now),
          ),
        ),
      );
      final service = ActiveEventSpawnService(
        session,
        const _FakeActiveEventRepository([_recentClickEvent]),
        baseChancePercent: 100,
        activeChancePercent: 100,
        now: () => now,
      );
      service.start();

      await service.pause();
      final pausedResult = await service.tick();

      expect(service.isRunning, isFalse);
      expect(pausedResult.status, ActiveEventSpawnStatus.skipped);
      expect(session.currentState.pendingActiveEvent, isNull);

      service.start();
      expect(service.isRunning, isTrue);
      await service.pause();
      service.dispose();
      session.dispose();
    });
  });

  group('ActiveEventUseCases', () {
    test('대기 이벤트를 수락하면 활성 이벤트로 이동한다', () async {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          pendingActiveEvent: PendingActiveEvent(
            definitionId: 'flow',
            createdAt: now,
            expiresAt: now.add(const Duration(seconds: 20)),
          ),
        ),
      );
      final useCase = AcceptActiveEventUseCase(
        session,
        const _FakeActiveEventRepository([_recentClickEvent]),
        now: () => now.add(const Duration(seconds: 1)),
      );

      final result = await useCase.execute();

      expect(result.isAccepted, true);
      expect(session.currentState.pendingActiveEvent, isNull);
      expect(session.currentState.activeEvents.keys, {'flow'});
      expect(
        session.currentState.activeEvents['flow']?.endsAt,
        now.add(const Duration(seconds: 61)),
      );

      session.dispose();
    });

    test('클릭 활동을 최근 활동으로 누적한다', () {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository();
      final useCase = RecordActivePlayUseCase(session, now: () => now);

      useCase.recordClick();
      useCase.recordClick();

      expect(session.currentState.activePlayStats.recentClickTimes, [now, now]);
      expect(session.currentState.activePlayStats.lastClickedAt, now);

      session.dispose();
    });
  });

  group('ActivePlayStats', () {
    final start = DateTime.utc(2026, 8, 1, 10);

    ActivePlayStats clicksEvery(Duration interval, int count) {
      var stats = const ActivePlayStats();
      for (var i = 0; i < count; i++) {
        stats = stats.recordClick(start.add(interval * i));
      }
      return stats;
    }

    test('최근 30초 안에 10회 클릭하면 클릭 플레이 중이다', () {
      final stats = clicksEvery(const Duration(seconds: 3), 10);

      expect(stats.isActiveAt(start.add(const Duration(seconds: 27))), isTrue);
    });

    test('간격이 30초 이내여도 최근 30초 안의 클릭이 10회 미만이면 아니다', () {
      final stats = clicksEvery(const Duration(seconds: 25), 20);
      final lastClick = start.add(const Duration(seconds: 25 * 19));

      expect(stats.isActiveAt(lastClick), isFalse);
    });

    test('연타 후 30초가 지나면 클릭 플레이가 끝난다', () {
      final stats = clicksEvery(const Duration(milliseconds: 100), 50);
      final lastClick = start.add(const Duration(milliseconds: 4900));

      expect(
        stats.isActiveAt(lastClick.add(const Duration(seconds: 1))),
        isTrue,
      );
      expect(
        stats.isActiveAt(lastClick.add(const Duration(seconds: 31))),
        isFalse,
      );
    });

    test('판정에 필요한 최근 10회까지만 보관한다', () {
      final stats = clicksEvery(const Duration(milliseconds: 100), 50);

      expect(stats.recentClickTimes, hasLength(activePlayRequiredClicks));
      expect(
        stats.lastClickedAt,
        start.add(const Duration(milliseconds: 4900)),
      );
    });
  });

  group('RuntimeActiveEventEffectCalculator', () {
    test('만료되지 않은 활성 이벤트 효과만 합산한다', () async {
      final now = DateTime.utc(2026, 8, 1, 10);
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          activeEvents: {
            'flow': ActiveEvent(
              definitionId: 'flow',
              startedAt: now.subtract(const Duration(seconds: 10)),
              endsAt: now.add(const Duration(seconds: 50)),
            ),
            'expired': ActiveEvent(
              definitionId: 'expired',
              startedAt: now.subtract(const Duration(seconds: 70)),
              endsAt: now.subtract(const Duration(seconds: 1)),
            ),
          },
        ),
      );
      final calculator = RuntimeActiveEventEffectCalculator(
        session,
        const _FakeActiveEventRepository([_recentClickEvent, _expiredEvent]),
        now: () => now,
      );

      final percent = await calculator.totalPercent(
        ActiveEventEffectType.clickCodePercent,
      );

      expect(percent, 50);

      session.dispose();
    });
  });
}

const _recentClickEvent = ActiveEventDefinition(
  id: 'flow',
  name: '몰입 코딩',
  description: '클릭 코드가 늘어납니다.',
  trigger: ActiveEventTrigger.recentClicks,
  acceptLimit: Duration(seconds: 20),
  duration: Duration(seconds: 60),
  weight: 1,
  effects: [
    ActiveEventEffect(type: ActiveEventEffectType.clickCodePercent, value: 50),
  ],
);

const _expiredEvent = ActiveEventDefinition(
  id: 'expired',
  name: '만료',
  description: '만료된 효과입니다.',
  trigger: ActiveEventTrigger.always,
  acceptLimit: Duration(seconds: 20),
  duration: Duration(seconds: 60),
  weight: 1,
  effects: [
    ActiveEventEffect(type: ActiveEventEffectType.clickCodePercent, value: 90),
  ],
);

final class _FakeActiveEventRepository implements ActiveEventRepository {
  const _FakeActiveEventRepository(this.events);

  final List<ActiveEventDefinition> events;

  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async {
    return events;
  }

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }
    return null;
  }
}
