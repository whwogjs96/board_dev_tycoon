import '../../domain/models/developer_trait.dart';

final class DeveloperTraitCatalogDto {
  DeveloperTraitCatalogDto({
    required this.schemaVersion,
    required List<DeveloperTraitDto> traits,
  }) : traits = List.unmodifiable(traits) {
    if (schemaVersion != currentSchemaVersion) {
      throw FormatException('지원하지 않는 개발자 특성 데이터 버전입니다: $schemaVersion');
    }
  }

  factory DeveloperTraitCatalogDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion', context: 'catalog');
    final rawTraits = json['traits'];
    if (rawTraits is! List<Object?>) {
      throw const FormatException('[catalog] "traits"는 배열이어야 합니다.');
    }

    final traits = rawTraits.indexed
        .map((entry) {
          final (index, value) = entry;
          if (value is! Map<String, Object?>) {
            throw FormatException('[catalog] traits[$index]는 객체여야 합니다.');
          }
          return DeveloperTraitDto.fromJson(value);
        })
        .toList(growable: false);

    return DeveloperTraitCatalogDto(
      schemaVersion: schemaVersion,
      traits: traits,
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final List<DeveloperTraitDto> traits;
}

final class DeveloperTraitDto {
  const DeveloperTraitDto({
    required this.id,
    required this.name,
    required this.description,
    required this.effects,
  });

  factory DeveloperTraitDto.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'trait');
    return DeveloperTraitDto(
      id: id,
      name: _readString(json, 'name', context: id),
      description: _readString(json, 'description', context: id),
      effects: DeveloperTraitEffectsDto.fromJson(
        _readObject(json, 'effects', context: id),
      ),
    );
  }

  final String id;
  final String name;
  final String description;
  final DeveloperTraitEffectsDto effects;

  DeveloperTrait toDomain() {
    try {
      return DeveloperTrait(
        id: id,
        name: name,
        description: description,
        effects: effects.toDomain(),
      );
    } on ArgumentError catch (error) {
      throw FormatException('[$id] 개발자 특성 설정이 올바르지 않습니다: ${error.message}');
    }
  }
}

final class DeveloperTraitEffectsDto {
  const DeveloperTraitEffectsDto({
    required this.codeProductionPercent,
    required this.salaryPercent,
    required this.stressBonus,
    required this.clickCodePercent,
    required this.maintenanceCodeReductionPercent,
    required this.operatingIncomePercent,
  });

  factory DeveloperTraitEffectsDto.fromJson(Map<String, Object?> json) {
    return DeveloperTraitEffectsDto(
      codeProductionPercent: _readOptionalInt(json, 'codeProductionPercent'),
      salaryPercent: _readOptionalInt(json, 'salaryPercent'),
      stressBonus: _readOptionalInt(json, 'stressBonus'),
      clickCodePercent: _readOptionalInt(json, 'clickCodePercent'),
      maintenanceCodeReductionPercent: _readOptionalInt(
        json,
        'maintenanceCodeReductionPercent',
      ),
      operatingIncomePercent: _readOptionalInt(json, 'operatingIncomePercent'),
    );
  }

  final int codeProductionPercent;
  final int salaryPercent;
  final int stressBonus;
  final int clickCodePercent;
  final int maintenanceCodeReductionPercent;
  final int operatingIncomePercent;

  DeveloperTraitEffects toDomain() {
    return DeveloperTraitEffects(
      codeProductionPercent: codeProductionPercent,
      salaryPercent: salaryPercent,
      stressBonus: stressBonus,
      clickCodePercent: clickCodePercent,
      maintenanceCodeReductionPercent: maintenanceCodeReductionPercent,
      operatingIncomePercent: operatingIncomePercent,
    );
  }
}

Map<String, Object?> _readObject(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('[$context] "$key"는 객체여야 합니다.');
  }
  return value;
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

int _readOptionalInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) {
    return 0;
  }
  if (value is! int) {
    throw FormatException('"$key"는 정수여야 합니다.');
  }
  return value;
}
