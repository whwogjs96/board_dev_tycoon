import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_activation_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActivateWelfareUseCase', () {
    test('구매한 복지를 활성화하고 복지 점수를 합산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
          activeWelfareItemIds: const {'coffee_machine'},
          welfareScore: 5,
        ),
      );

      final result = await context.activateWelfare.execute('monitor_upgrade');

      expect(result.status, ActivateWelfareStatus.activated);
      expect(context.session.currentState.activeWelfareItemIds, {
        'coffee_machine',
        'monitor_upgrade',
      });
      expect(context.session.currentState.welfareScore, 13);

      context.dispose();
    });

    test('존재하지 않는 복지는 활성화하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.activateWelfare.execute('unknown');

      expect(result.status, ActivateWelfareStatus.notFound);
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('구매하지 않은 복지는 활성화하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState());

      final result = await context.activateWelfare.execute('coffee_machine');

      expect(result.status, ActivateWelfareStatus.notOwned);
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('이미 활성화된 복지는 중복 활성화하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'coffee_machine'},
          welfareScore: 5,
        ),
      );

      final result = await context.activateWelfare.execute('coffee_machine');

      expect(result.status, ActivateWelfareStatus.alreadyActive);
      expect(context.session.currentState.activeWelfareItemIds, {
        'coffee_machine',
      });
      expect(context.session.currentState.welfareScore, 5);

      context.dispose();
    });
  });

  group('DeactivateWelfareUseCase', () {
    test('활성 복지를 끄고 복지 점수를 다시 계산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
          activeWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
          welfareScore: 13,
        ),
      );

      final result = await context.deactivateWelfare.execute('coffee_machine');

      expect(result.status, DeactivateWelfareStatus.deactivated);
      expect(context.session.currentState.activeWelfareItemIds, {
        'monitor_upgrade',
      });
      expect(context.session.currentState.welfareScore, 8);

      context.dispose();
    });

    test('존재하지 않는 복지는 비활성화하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'coffee_machine'},
          welfareScore: 5,
        ),
      );

      final result = await context.deactivateWelfare.execute('unknown');

      expect(result.status, DeactivateWelfareStatus.notFound);
      expect(context.session.currentState.activeWelfareItemIds, {
        'coffee_machine',
      });
      expect(context.session.currentState.welfareScore, 5);

      context.dispose();
    });

    test('활성화되지 않은 복지는 비활성화하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.deactivateWelfare.execute('coffee_machine');

      expect(result.status, DeactivateWelfareStatus.notActive);
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);
      expect(context.session.currentState.welfareScore, 0);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    welfareRepository = _FakeWelfareRepository(_welfareItems);
    session = InMemoryGameSessionRepository(initialState: initialState);
    activateWelfare = ActivateWelfareUseCase(welfareRepository, session);
    deactivateWelfare = DeactivateWelfareUseCase(welfareRepository, session);
  }

  late final WelfareRepository welfareRepository;
  late final InMemoryGameSessionRepository session;
  late final ActivateWelfareUseCase activateWelfare;
  late final DeactivateWelfareUseCase deactivateWelfare;

  void dispose() => session.dispose();
}

final _welfareItems = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '기본 복지',
    purchaseCost: 500,
    welfareScore: 5,
    upkeepCostPerSecond: 1,
  ),
  WelfareItem(
    id: 'monitor_upgrade',
    name: '모니터 업그레이드',
    description: '작업 환경 개선',
    purchaseCost: 800,
    welfareScore: 8,
    upkeepCostPerSecond: 2,
  ),
];

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<List<WelfareItem>> getWelfareItems({
    bool forceRefresh = false,
  }) async => items;

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}
