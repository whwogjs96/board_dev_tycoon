import 'welfare_effect.dart';

final class WelfareItem {
  WelfareItem({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCost,
    required this.welfareScore,
    required this.upkeepCostPerSecond,
    List<String> unlockConditionIds = const [],
    List<WelfareEffect> effects = const [],
  }) : unlockConditionIds = List.unmodifiable(unlockConditionIds),
       effects = List.unmodifiable(effects) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '복지 ID는 비어 있을 수 없습니다.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', '복지 이름은 비어 있을 수 없습니다.');
    }
    if (purchaseCost < 0) {
      throw ArgumentError.value(
        purchaseCost,
        'purchaseCost',
        '복지 구매 비용은 음수일 수 없습니다.',
      );
    }
    if (welfareScore <= 0) {
      throw ArgumentError.value(
        welfareScore,
        'welfareScore',
        '복지 점수는 0보다 커야 합니다.',
      );
    }
    if (upkeepCostPerSecond <= 0) {
      throw ArgumentError.value(
        upkeepCostPerSecond,
        'upkeepCostPerSecond',
        '모든 복지는 0보다 큰 초당 유지 비용이 필요합니다.',
      );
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
  final int welfareScore;
  final int upkeepCostPerSecond;
  final List<String> unlockConditionIds;
  final List<WelfareEffect> effects;
}
