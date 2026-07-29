import '../../domain/models/equipment_item.dart';
import '../../domain/models/welfare_effect.dart';

final class EquipmentCatalogDto {
  const EquipmentCatalogDto({required this.schemaVersion, required this.items});

  factory EquipmentCatalogDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion', context: 'equipment');
    if (schemaVersion != 1) {
      throw FormatException('지원하지 않는 장비 스키마 버전입니다: $schemaVersion');
    }

    final rawItems = json['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException('[equipment] "items"는 배열이어야 합니다.');
    }

    return EquipmentCatalogDto(
      schemaVersion: schemaVersion,
      items: List.unmodifiable(
        rawItems.indexed.map((entry) {
          final (index, value) = entry;
          if (value is! Map<String, Object?>) {
            throw FormatException('[equipment] items[$index]는 객체여야 합니다.');
          }
          return EquipmentItemDto.fromJson(value);
        }),
      ),
    );
  }

  final int schemaVersion;
  final List<EquipmentItemDto> items;
}

final class EquipmentItemDto {
  const EquipmentItemDto({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCost,
    required this.baseUpgradeCost,
    required this.maxLevel,
    required this.unlockConditionIds,
    required this.effects,
  });

  factory EquipmentItemDto.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'equipment');
    return EquipmentItemDto(
      id: id,
      name: _readString(json, 'name', context: id),
      description: _readString(json, 'description', context: id),
      purchaseCost: _readInt(json, 'purchaseCost', context: id),
      baseUpgradeCost: _readInt(json, 'baseUpgradeCost', context: id),
      maxLevel: _readInt(json, 'maxLevel', context: id),
      unlockConditionIds: _readStringList(
        json,
        'unlockConditionIds',
        context: id,
      ),
      effects: _readEffectList(json, 'effects', context: id),
    );
  }

  final String id;
  final String name;
  final String description;
  final int purchaseCost;
  final int baseUpgradeCost;
  final int maxLevel;
  final List<String> unlockConditionIds;
  final List<EquipmentEffectDto> effects;

  EquipmentItem toDomain() {
    return EquipmentItem(
      id: id,
      name: name,
      description: description,
      purchaseCost: purchaseCost,
      baseUpgradeCost: baseUpgradeCost,
      maxLevel: maxLevel,
      unlockConditionIds: unlockConditionIds,
      effects: effects
          .map((effect) => effect.toDomain())
          .toList(growable: false),
    );
  }
}

final class EquipmentEffectDto {
  const EquipmentEffectDto({required this.type, required this.value});

  factory EquipmentEffectDto.fromJson(
    Map<String, Object?> json,
    String context,
  ) {
    return EquipmentEffectDto(
      type: _readEffectType(json, 'type', context: context),
      value: _readInt(json, 'value', context: context),
    );
  }

  final WelfareEffectType type;
  final int value;

  WelfareEffect toDomain() {
    return WelfareEffect(type: type, value: value);
  }
}

String _readString(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('[$context] "$key"는 문자열이어야 합니다.');
  }
  return value;
}

int _readInt(Map<String, Object?> json, String key, {required String context}) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('[$context] "$key"는 정수여야 합니다.');
  }
  return value;
}

List<String> _readStringList(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('[$context] "$key"는 배열이어야 합니다.');
  }

  return List.unmodifiable(
    value.indexed.map((entry) {
      final (index, item) = entry;
      if (item is! String) {
        throw FormatException('[$context] $key[$index]는 문자열이어야 합니다.');
      }
      return item;
    }),
  );
}

List<EquipmentEffectDto> _readEffectList(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value == null) {
    return const [];
  }
  if (value is! List<Object?>) {
    throw FormatException('[$context] "$key"는 배열이어야 합니다.');
  }

  return List.unmodifiable(
    value.indexed.map((entry) {
      final (index, item) = entry;
      if (item is! Map<String, Object?>) {
        throw FormatException('[$context] $key[$index]는 객체여야 합니다.');
      }
      return EquipmentEffectDto.fromJson(item, '$context.$key[$index]');
    }),
  );
}

WelfareEffectType _readEffectType(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = _readString(json, key, context: context);
  return switch (value) {
    'developerCodePercent' => WelfareEffectType.developerCodePercent,
    'payrollDebtSpeedPercent' => WelfareEffectType.payrollDebtSpeedPercent,
    'candidateHighGradeChancePercent' =>
      WelfareEffectType.candidateHighGradeChancePercent,
    'clickCodePercent' => WelfareEffectType.clickCodePercent,
    'resignationCountdownPercent' =>
      WelfareEffectType.resignationCountdownPercent,
    'hireCapacity' => WelfareEffectType.hireCapacity,
    _ => throw FormatException('[$context] 지원하지 않는 장비 효과 타입입니다: $value'),
  };
}
