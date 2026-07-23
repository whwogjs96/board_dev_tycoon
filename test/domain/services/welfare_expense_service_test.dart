import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/models/welfare_shutdown_priority.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/welfare_expense_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WelfareExpenseService', () {
    test('활성 복지 유지비를 보유 자금에서 차감한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          welfareScore: 17,
          ownedWelfareItemIds: const {'coffee_machine', 'office_chair'},
          activeWelfareItemIds: const {'coffee_machine', 'office_chair'},
        ),
      );

      final result = await context.service.tick();

      expect(result.upkeepCost, 4);
      expect(result.paid, 4);
      expect(result.didDisableWelfare, false);
      expect(context.session.currentState.money, 96);
      expect(context.session.currentState.activeWelfareItemIds, {
        'coffee_machine',
        'office_chair',
      });
      expect(context.session.currentState.welfareScore, 17);

      context.dispose();
    });

    test('유지비가 부족하면 우선순위와 큰 지출 순서로 복지를 비활성화한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 3,
          welfareScore: 32,
          ownedWelfareItemIds: const {
            'coffee_machine',
            'office_chair',
            'monitor_upgrade',
          },
          activeWelfareItemIds: const {
            'coffee_machine',
            'office_chair',
            'monitor_upgrade',
          },
          welfareShutdownPriorities: const {
            'coffee_machine': WelfareShutdownPriority.protected,
            'office_chair': WelfareShutdownPriority.early,
          },
        ),
      );

      final result = await context.service.tick();

      expect(result.upkeepCost, 12);
      expect(result.paid, 1);
      expect(result.disabledWelfareItemIds, {
        'office_chair',
        'monitor_upgrade',
      });
      expect(context.session.currentState.money, 2);
      expect(context.session.currentState.activeWelfareItemIds, {
        'coffee_machine',
      });
      expect(context.session.currentState.welfareScore, 5);

      context.dispose();
    });

    test('유지비 부족으로 복지가 자동 비활성화되면 알림을 보낸다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 3,
          welfareScore: 32,
          ownedWelfareItemIds: const {
            'coffee_machine',
            'office_chair',
            'monitor_upgrade',
          },
          activeWelfareItemIds: const {
            'coffee_machine',
            'office_chair',
            'monitor_upgrade',
          },
          welfareShutdownPriorities: const {
            'coffee_machine': WelfareShutdownPriority.protected,
            'office_chair': WelfareShutdownPriority.early,
          },
        ),
      );

      final notificationFuture = context.service.notifications.first;
      final result = await context.service.tick();
      final notification = await notificationFuture.timeout(
        const Duration(seconds: 1),
      );

      expect(result.didDisableWelfare, true);
      expect(
        notification.disabledWelfareItems.map((item) => item.name),
        containsAllInOrder(['고급 사무용 의자', '모니터 업그레이드']),
      );

      context.dispose();
    });

    test('활성 복지가 없으면 차감하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.service.tick();

      expect(result.upkeepCost, 0);
      expect(context.session.currentState.money, 100);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    service = WelfareExpenseService(session, _FakeWelfareRepository(_items));
  }

  late final InMemoryGameSessionRepository session;
  late final WelfareExpenseService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

final _items = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '',
    purchaseCost: 500,
    welfareScore: 5,
    upkeepCostPerSecond: 1,
  ),
  WelfareItem(
    id: 'office_chair',
    name: '고급 사무용 의자',
    description: '',
    purchaseCost: 1800,
    welfareScore: 12,
    upkeepCostPerSecond: 3,
  ),
  WelfareItem(
    id: 'monitor_upgrade',
    name: '모니터 업그레이드',
    description: '',
    purchaseCost: 2400,
    welfareScore: 15,
    upkeepCostPerSecond: 8,
  ),
];

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
  }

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
