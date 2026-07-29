import '../../domain/models/welfare_item.dart';
import '../../domain/models/welfare_effect.dart';

final class WelfareCatalogDto {
  const WelfareCatalogDto({required this.schemaVersion, required this.items});

  factory WelfareCatalogDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion', context: 'welfare');
    if (schemaVersion != 1) {
      throw FormatException('지원하지 않는 복지 스키마 버전입니다: $schemaVersion');
    }

    final rawItems = json['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException('[welfare] "items"는 배열이어야 합니다.');
    }

    return WelfareCatalogDto(
      schemaVersion: schemaVersion,
      items: List.unmodifiable(
        rawItems.indexed.map((entry) {
          final (index, value) = entry;
          if (value is! Map<String, Object?>) {
            throw FormatException('[welfare] items[$index]는 객체여야 합니다.');
          }
          return WelfareItemDto.fromJson(value);
        }),
      ),
    );
  }

  final int schemaVersion;
  final List<WelfareItemDto> items;
}

final class WelfareItemDto {
  const WelfareItemDto({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCost,
    required this.welfareScore,
    required this.upkeepCostPerSecond,
    required this.unlockConditionIds,
    required this.effects,
  });

  factory WelfareItemDto.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'welfare');
    return WelfareItemDto(
      id: id,
      name: _readString(json, 'name', context: id),
      description: _readString(json, 'description', context: id),
      purchaseCost: _readInt(json, 'purchaseCost', context: id),
      welfareScore: _readInt(json, 'welfareScore', context: id),
      upkeepCostPerSecond: _readInt(json, 'upkeepCostPerSecond', context: id),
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
  final int welfareScore;
  final int upkeepCostPerSecond;
  final List<String> unlockConditionIds;
  final List<WelfareEffectDto> effects;

  WelfareItem toDomain() {
    return WelfareItem(
      id: id,
      name: name,
      description: description,
      purchaseCost: purchaseCost,
      welfareScore: welfareScore,
      upkeepCostPerSecond: upkeepCostPerSecond,
      unlockConditionIds: unlockConditionIds,
      effects: effects
          .map((effect) => effect.toDomain())
          .toList(growable: false),
    );
  }
}

final class WelfareEffectDto {
  const WelfareEffectDto({required this.type, required this.value});

  factory WelfareEffectDto.fromJson(Map<String, Object?> json, String context) {
    return WelfareEffectDto(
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

List<WelfareEffectDto> _readEffectList(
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
      return WelfareEffectDto.fromJson(item, '$context.$key[$index]');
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
    _ => throw FormatException('[$context] 지원하지 않는 복지 효과 타입입니다: $value'),
  };
}
