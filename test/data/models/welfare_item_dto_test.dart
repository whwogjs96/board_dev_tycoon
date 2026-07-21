import 'package:board_dev_tycoon/data/models/welfare_item_dto.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WelfareItemDto', () {
    test('복지 JSON을 Domain 모델로 변환한다', () {
      final dto = WelfareItemDto.fromJson({
        'id': 'coffee_machine',
        'name': '커피 머신',
        'description': '기본 복지',
        'purchaseCost': 500,
        'welfareScore': 5,
        'upkeepCostPerSecond': 1,
        'unlockConditionIds': <Object?>[],
        'effects': [
          {'type': 'developerCodePercent', 'value': 5},
        ],
      });

      final item = dto.toDomain();

      expect(item.id, 'coffee_machine');
      expect(item.purchaseCost, 500);
      expect(item.welfareScore, 5);
      expect(item.upkeepCostPerSecond, 1);
      expect(item.effects.first.type, WelfareEffectType.developerCodePercent);
      expect(item.effects.first.value, 5);
    });

    test('지속 비용이 없는 복지 JSON은 Domain 변환 시 거부된다', () {
      final dto = WelfareItemDto.fromJson({
        'id': 'free_welfare',
        'name': '무료 복지',
        'description': '잘못된 데이터',
        'purchaseCost': 100,
        'welfareScore': 1,
        'upkeepCostPerSecond': 0,
        'unlockConditionIds': <Object?>[],
      });

      expect(dto.toDomain, throwsArgumentError);
    });

    test('카탈로그 스키마 버전과 복지 배열을 변환한다', () {
      final catalog = WelfareCatalogDto.fromJson({
        'schemaVersion': 1,
        'items': [
          {
            'id': 'coffee_machine',
            'name': '커피 머신',
            'description': '기본 복지',
            'purchaseCost': 500,
            'welfareScore': 5,
            'upkeepCostPerSecond': 1,
            'unlockConditionIds': <Object?>[],
          },
        ],
      });

      expect(catalog.schemaVersion, 1);
      expect(catalog.items, hasLength(1));
    });

    test('잘못된 필드 타입이면 FormatException을 던진다', () {
      expect(
        () => WelfareItemDto.fromJson({
          'id': 'coffee_machine',
          'name': '커피 머신',
          'description': '기본 복지',
          'purchaseCost': '500',
          'welfareScore': 5,
          'upkeepCostPerSecond': 1,
          'unlockConditionIds': <Object?>[],
        }),
        throwsFormatException,
      );
    });

    test('지원하지 않는 효과 타입이면 FormatException을 던진다', () {
      expect(
        () => WelfareItemDto.fromJson({
          'id': 'coffee_machine',
          'name': '커피 머신',
          'description': '기본 복지',
          'purchaseCost': 500,
          'welfareScore': 5,
          'upkeepCostPerSecond': 1,
          'unlockConditionIds': <Object?>[],
          'effects': [
            {'type': 'unknownEffect', 'value': 5},
          ],
        }),
        throwsFormatException,
      );
    });
  });
}
