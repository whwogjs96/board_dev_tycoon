import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_purchase_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PurchaseWelfareUseCase', () {
    test('돈이 충분하면 구매 비용을 차감하고 복지를 소유 목록에 추가한다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.purchased);
      expect(result.item?.id, 'coffee_machine');
      expect(context.session.currentState.money, 500);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'coffee_machine',
      });
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('복지 아이템 스냅샷을 직접 구매한다', () {
      final item = WelfareItem(
        id: 'monitor_upgrade',
        name: '모니터 업그레이드',
        description: '작업 환경 개선',
        purchaseCost: 800,
        welfareScore: 8,
        upkeepCostPerSecond: 2,
      );
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = context.purchaseWelfare.executeItem(item);

      expect(result.status, PurchaseWelfareStatus.purchased);
      expect(context.session.currentState.money, 200);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'monitor_upgrade',
      });

      context.dispose();
    });

    test('존재하지 않는 복지는 구매하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = await context.purchaseWelfare.execute('unknown');

      expect(result.status, PurchaseWelfareStatus.notFound);
      expect(context.session.currentState.money, 1000);
      expect(context.session.currentState.ownedWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('이미 구매한 복지는 중복 구매하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.alreadyOwned);
      expect(context.session.currentState.money, 1000);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'coffee_machine',
      });

      context.dispose();
    });

    test('구매 비용이 부족하면 구매하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 499));

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.notEnoughMoney);
      expect(context.session.currentState.money, 499);
      expect(context.session.currentState.ownedWelfareItemIds, isEmpty);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({GameSessionState? initialState}) {
    welfareRepository = _FakeWelfareRepository(_welfareItems);
    session = InMemoryGameSessionRepository(initialState: initialState);
    purchaseWelfare = PurchaseWelfareUseCase(welfareRepository, session);
  }

  late final WelfareRepository welfareRepository;
  late final InMemoryGameSessionRepository session;
  late final PurchaseWelfareUseCase purchaseWelfare;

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
