import 'welfare_effect.dart';

final class EquipmentItem {
  EquipmentItem({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCost,
    required this.baseUpgradeCost,
    required this.maxLevel,
    List<String> unlockConditionIds = const [],
    List<WelfareEffect> effects = const [],
  }) : unlockConditionIds = List.unmodifiable(unlockConditionIds),
       effects = List.unmodifiable(effects) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '장비 ID는 비어 있을 수 없습니다.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', '장비 이름은 비어 있을 수 없습니다.');
    }
    if (purchaseCost < 0) {
      throw ArgumentError.value(
        purchaseCost,
        'purchaseCost',
        '장비 구매 비용은 음수일 수 없습니다.',
      );
    }
    if (baseUpgradeCost <= 0) {
      throw ArgumentError.value(
        baseUpgradeCost,
        'baseUpgradeCost',
        '장비 기본 업그레이드 비용은 0보다 커야 합니다.',
      );
    }
    if (maxLevel <= 0) {
      throw ArgumentError.value(maxLevel, 'maxLevel', '장비 최대 레벨은 0보다 커야 합니다.');
    }

    final uniqueUnlockConditionIds = <String>{};
    for (final conditionId in this.unlockConditionIds) {
      if (conditionId.trim().isEmpty) {
        throw ArgumentError.value(
          unlockConditionIds,
          'unlockConditionIds',
          '해금 조건 ID는 비어 있을 수 없습니다.',
        );
      }
      if (!uniqueUnlockConditionIds.add(conditionId)) {
        throw ArgumentError.value(
          unlockConditionIds,
          'unlockConditionIds',
          '중복된 해금 조건 ID가 있습니다: $conditionId',
        );
      }
    }
  }

  final String id;
  final String name;
  final String description;
  final int purchaseCost;
  final int baseUpgradeCost;
  final int maxLevel;
  final List<String> unlockConditionIds;
  final List<WelfareEffect> effects;

  int upgradeCostForLevel(int currentLevel) {
    if (currentLevel >= maxLevel) {
      return 0;
    }
    return baseUpgradeCost * currentLevel;
  }
}
