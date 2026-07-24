import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActiveWelfareEffectCalculator', () {
    test('활성 복지의 같은 타입 효과를 합산한다', () async {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'pc', 'snack', 'inactive'},
          activeWelfareItemIds: const {'pc', 'snack'},
        ),
      );
      final calculator = ActiveWelfareEffectCalculator(
        session,
        _FakeWelfareRepository(_items),
        const _FakeEquipmentRepository([]),
      );

      final developerCodePercent = await calculator.totalPercent(
        WelfareEffectType.developerCodePercent,
      );
      final payrollDebtSpeedPercent = await calculator.totalPercent(
        WelfareEffectType.payrollDebtSpeedPercent,
      );

      expect(developerCodePercent, 8);
      expect(payrollDebtSpeedPercent, 5);

      session.dispose();
    });

    test('활성 복지가 없으면 0을 반환한다', () async {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(ownedWelfareItemIds: const {'pc'}),
      );
      final calculator = ActiveWelfareEffectCalculator(
        session,
        _FakeWelfareRepository(_items),
        const _FakeEquipmentRepository([]),
      );

      final percent = await calculator.totalPercent(
        WelfareEffectType.developerCodePercent,
      );

      expect(percent, 0);

      session.dispose();
    });

    test('활성 장비 효과를 레벨만큼 합산한다', () async {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          ownedEquipmentItemIds: const {'developer_pc'},
          activeEquipmentItemIds: const {'developer_pc'},
          equipmentLevels: const {'developer_pc': 3},
        ),
      );
      final calculator = ActiveWelfareEffectCalculator(
        session,
        const _FakeWelfareRepository([]),
        _FakeEquipmentRepository(_equipmentItems),
      );

      final percent = await calculator.totalPercent(
        WelfareEffectType.developerCodePercent,
      );

      expect(percent, 6);

      session.dispose();
    });
  });

  test('퍼센트 보너스와 감소를 정수로 적용한다', () {
    expect(applyPercentBonus(12, 5), 12);
    expect(applyPercentBonus(20, 5), 21);
    expect(applyPercentReduction(1, 5), 1);
    expect(applyPercentReduction(20, 5), 19);
    expect(applyPercentReduction(20, 100), 0);
  });
}

final _items = <WelfareItem>[
  WelfareItem(
    id: 'pc',
    name: 'PC',
    description: '',
    purchaseCost: 100,
    welfareScore: 1,
    upkeepCostPerSecond: 1,
    effects: [
      WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 5),
      WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 3),
    ],
  ),
  WelfareItem(
    id: 'snack',
    name: '간식',
    description: '',
    purchaseCost: 100,
    welfareScore: 1,
    upkeepCostPerSecond: 1,
    effects: [
      WelfareEffect(type: WelfareEffectType.payrollDebtSpeedPercent, value: 5),
    ],
  ),
  WelfareItem(
    id: 'inactive',
    name: '비활성',
    description: '',
    purchaseCost: 100,
    welfareScore: 1,
    upkeepCostPerSecond: 1,
    effects: [
      WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 90),
    ],
  ),
];

final _equipmentItems = <EquipmentItem>[
  EquipmentItem(
    id: 'developer_pc',
    name: '개발용 PC',
    description: '',
    purchaseCost: 100,
    baseUpgradeCost: 50,
    maxLevel: 5,
    effects: [
      WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 2),
    ],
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

final class _FakeEquipmentRepository implements EquipmentRepository {
  const _FakeEquipmentRepository(this.items);

  final List<EquipmentItem> items;

  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async {
    return items;
  }

  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}
