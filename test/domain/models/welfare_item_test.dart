import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WelfareItem', () {
    test('복지 정보를 생성한다', () {
      final item = WelfareItem(
        id: 'coffee_machine',
        name: '커피 머신',
        description: '기본 복지',
        purchaseCost: 500,
        welfareScore: 5,
        upkeepCostPerSecond: 1,
      );

      expect(item.id, 'coffee_machine');
      expect(item.welfareScore, 5);
      expect(item.upkeepCostPerSecond, 1);
    });

    test('복지 효과를 저장한다', () {
      final item = WelfareItem(
        id: 'high_end_pc',
        name: '고성능 개발 PC',
        description: '생산량 보너스',
        purchaseCost: 5200,
        welfareScore: 28,
        upkeepCostPerSecond: 10,
        effects: [
          WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 5),
        ],
      );

      expect(item.effects, hasLength(1));
      expect(item.effects.first.type, WelfareEffectType.developerCodePercent);
      expect(item.effects.first.value, 5);
    });

    test('0 이하 복지 효과 값을 거부한다', () {
      expect(
        () => WelfareEffect(
          type: WelfareEffectType.developerCodePercent,
          value: 0,
        ),
        throwsArgumentError,
      );
    });

    test('모든 복지는 0보다 큰 지속 비용이 필요하다', () {
      expect(
        () => WelfareItem(
          id: 'free_snack',
          name: '무료 간식',
          description: '잘못된 복지',
          purchaseCost: 100,
          welfareScore: 1,
          upkeepCostPerSecond: 0,
        ),
        throwsArgumentError,
      );
    });

    test('중복 해금 조건 ID를 거부한다', () {
      expect(
        () => WelfareItem(
          id: 'office_chair',
          name: '고급 사무용 의자',
          description: '중복 조건',
          purchaseCost: 1800,
          welfareScore: 12,
          upkeepCostPerSecond: 3,
          unlockConditionIds: const [
            'complete_d_projects_3',
            'complete_d_projects_3',
          ],
        ),
        throwsArgumentError,
      );
    });
  });
}
