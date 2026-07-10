import '../../domain/models/welfare_item.dart';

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
    );
  }

  final String id;
  final String name;
  final String description;
  final int purchaseCost;
  final int welfareScore;
  final int upkeepCostPerSecond;
  final List<String> unlockConditionIds;

  WelfareItem toDomain() {
    return WelfareItem(
      id: id,
      name: name,
      description: description,
      purchaseCost: purchaseCost,
      welfareScore: welfareScore,
      upkeepCostPerSecond: upkeepCostPerSecond,
      unlockConditionIds: unlockConditionIds,
    );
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
