import '../../domain/models/developer.dart';
import '../../domain/models/developer_grade.dart';
import '../../domain/models/developer_part.dart';

final class DeveloperCatalogDto {
  DeveloperCatalogDto({
    required this.schemaVersion,
    required List<DeveloperDto> developers,
  }) : developers = List.unmodifiable(developers) {
    if (schemaVersion != currentSchemaVersion) {
      throw FormatException('지원하지 않는 개발자 데이터 버전입니다: $schemaVersion');
    }
  }

  factory DeveloperCatalogDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion', context: 'catalog');
    final rawDevelopers = json['developers'];
    if (rawDevelopers is! List<Object?>) {
      throw const FormatException('[catalog] "developers"는 배열이어야 합니다.');
    }

    final developers = rawDevelopers.indexed
        .map((entry) {
          final (index, value) = entry;
          if (value is! Map<String, Object?>) {
            throw FormatException('[catalog] developers[$index]는 객체여야 합니다.');
          }
          return DeveloperDto.fromJson(value);
        })
        .toList(growable: false);

    return DeveloperCatalogDto(
      schemaVersion: schemaVersion,
      developers: developers,
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final List<DeveloperDto> developers;
}

final class DeveloperDto {
  const DeveloperDto({
    required this.id,
    required this.name,
    required this.grade,
    required this.parts,
    required this.codePerSecond,
    required this.salary,
    required this.stress,
    required this.hireCost,
    required this.traitIds,
  });

  factory DeveloperDto.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'developer');
    return DeveloperDto(
      id: id,
      name: _readString(json, 'name', context: id),
      grade: _readEnum(json, 'grade', DeveloperGrade.values, context: id),
      parts: _readEnumSet(json, 'parts', DeveloperPart.values, context: id),
      codePerSecond: _readInt(json, 'codePerSecond', context: id),
      salary: _readInt(json, 'salary', context: id),
      stress: _readInt(json, 'stress', context: id),
      hireCost: _readInt(json, 'hireCost', context: id),
      traitIds: _readUniqueStringList(json, 'traitIds', context: id),
    );
  }

  final String id;
  final String name;
  final DeveloperGrade grade;
  final Set<DeveloperPart> parts;
  final int codePerSecond;
  final int salary;
  final int stress;
  final int hireCost;
  final List<String> traitIds;

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'grade': grade.name,
      'parts': parts.map((part) => part.name).toList(growable: false),
      'codePerSecond': codePerSecond,
      'salary': salary,
      'stress': stress,
      'hireCost': hireCost,
      'traitIds': traitIds,
    };
  }

  Developer toDomain() {
    try {
      return Developer(
        id: id,
        name: name,
        grade: grade,
        parts: parts,
        codePerSecond: codePerSecond,
        salary: salary,
        stress: stress,
        hireCost: hireCost,
        traitIds: traitIds,
      );
    } on ArgumentError catch (error) {
      throw FormatException('[$id] 개발자 설정이 올바르지 않습니다: ${error.message}');
    }
  }

  static DeveloperDto fromDomain(Developer developer) {
    return DeveloperDto(
      id: developer.id,
      name: developer.name,
      grade: developer.grade,
      parts: developer.parts,
      codePerSecond: developer.codePerSecond,
      salary: developer.salary,
      stress: developer.stress,
      hireCost: developer.hireCost,
      traitIds: developer.traitIds,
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

T _parseEnum<T extends Enum>(
  Object? value,
  List<T> values, {
  required String key,
  required String context,
}) {
  if (value is! String) {
    throw FormatException('[$context] "$key" 값은 문자열이어야 합니다.');
  }
  for (final candidate in values) {
    if (candidate.name == value) {
      return candidate;
    }
  }

  final allowed = values.map((candidate) => candidate.name).join(', ');
  throw FormatException(
    '[$context] "$key" 값 "$value"는 지원하지 않습니다. 허용값: $allowed',
  );
}

T _readEnum<T extends Enum>(
  Map<String, Object?> json,
  String key,
  List<T> values, {
  required String context,
}) {
  return _parseEnum(json[key], values, key: key, context: context);
}

Set<T> _readEnumSet<T extends Enum>(
  Map<String, Object?> json,
  String key,
  List<T> values, {
  required String context,
}) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('[$context] "$key"는 배열이어야 합니다.');
  }

  final result = <T>{};
  for (final rawValue in value) {
    final parsed = _parseEnum(rawValue, values, key: key, context: context);
    if (!result.add(parsed)) {
      throw FormatException('[$context] "$key"에 중복 값 "${parsed.name}"이 있습니다.');
    }
  }
  return Set.unmodifiable(result);
}

List<String> _readUniqueStringList(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('[$context] "$key"는 배열이어야 합니다.');
  }

  final result = <String>[];
  final uniqueValues = <String>{};
  for (final rawValue in value) {
    if (rawValue is! String) {
      throw FormatException('[$context] "$key" 값은 문자열이어야 합니다.');
    }
    if (!uniqueValues.add(rawValue)) {
      throw FormatException('[$context] "$key"에 중복 값 "$rawValue"가 있습니다.');
    }
    result.add(rawValue);
  }
  return List.unmodifiable(result);
}
