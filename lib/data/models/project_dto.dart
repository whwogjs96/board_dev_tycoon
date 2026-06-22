import '../../domain/models/developer_part.dart';
import '../../domain/models/project.dart';
import '../../domain/models/project_difficulty.dart';
import '../../domain/models/project_grade.dart';
import '../../domain/models/project_type.dart';

sealed class ProjectDto {
  ProjectDto({
    required this.id,
    required this.name,
    required this.description,
    required this.grade,
    required this.requiredCode,
    required this.requiredParts,
  });

  factory ProjectDto.fromJson(Map<String, Object?> json) {
    final common = _CommonProjectFields.fromJson(json);
    final type = _readEnum(
      json,
      'type',
      ProjectType.values,
      context: common.id,
    );

    return switch (type) {
      ProjectType.outsource => OutsourceProjectDto(
        id: common.id,
        name: common.name,
        description: common.description,
        grade: common.grade,
        requiredCode: common.requiredCode,
        requiredParts: common.requiredParts,
        difficulty: _readEnum(
          json,
          'difficulty',
          ProjectDifficulty.values,
          context: common.id,
        ),
        rewardMoney: _readInt(json, 'rewardMoney', context: common.id),
      ),
      ProjectType.product => ProductProjectDto(
        id: common.id,
        name: common.name,
        description: common.description,
        grade: common.grade,
        requiredCode: common.requiredCode,
        requiredParts: common.requiredParts,
        incomePerSecond: _readInt(json, 'incomePerSecond', context: common.id),
        maintenanceCodePerSecond: _readInt(
          json,
          'maintenanceCodePerSecond',
          context: common.id,
        ),
      ),
    };
  }

  final String id;
  final String name;
  final String description;
  final ProjectGrade grade;
  final int requiredCode;
  final Map<DeveloperPart, int> requiredParts;

  Project toDomain();
}

final class OutsourceProjectDto extends ProjectDto {
  OutsourceProjectDto({
    required super.id,
    required super.name,
    required super.description,
    required super.grade,
    required super.requiredCode,
    required super.requiredParts,
    required this.difficulty,
    required this.rewardMoney,
  });

  final ProjectDifficulty difficulty;
  final int rewardMoney;

  @override
  OutsourceProject toDomain() {
    return OutsourceProject(
      id: id,
      name: name,
      description: description,
      grade: grade,
      requiredCode: requiredCode,
      requiredParts: requiredParts,
      difficulty: difficulty,
      rewardMoney: rewardMoney,
    );
  }
}

final class ProductProjectDto extends ProjectDto {
  ProductProjectDto({
    required super.id,
    required super.name,
    required super.description,
    required super.grade,
    required super.requiredCode,
    required super.requiredParts,
    required this.incomePerSecond,
    required this.maintenanceCodePerSecond,
  });

  final int incomePerSecond;
  final int maintenanceCodePerSecond;

  @override
  ProductProject toDomain() {
    return ProductProject(
      id: id,
      name: name,
      description: description,
      grade: grade,
      requiredCode: requiredCode,
      requiredParts: requiredParts,
      incomePerSecond: incomePerSecond,
      maintenanceCodePerSecond: maintenanceCodePerSecond,
    );
  }
}

final class _CommonProjectFields {
  const _CommonProjectFields({
    required this.id,
    required this.name,
    required this.description,
    required this.grade,
    required this.requiredCode,
    required this.requiredParts,
  });

  factory _CommonProjectFields.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'project');
    return _CommonProjectFields(
      id: id,
      name: _readString(json, 'name', context: id),
      description: _readString(json, 'description', context: id),
      grade: _readEnum(json, 'grade', ProjectGrade.values, context: id),
      requiredCode: _readInt(json, 'requiredCode', context: id),
      requiredParts: _readRequiredParts(json, context: id),
    );
  }

  final String id;
  final String name;
  final String description;
  final ProjectGrade grade;
  final int requiredCode;
  final Map<DeveloperPart, int> requiredParts;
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

T _readEnum<T extends Enum>(
  Map<String, Object?> json,
  String key,
  List<T> values, {
  required String context,
}) {
  final value = _readString(json, key, context: context);
  for (final candidate in values) {
    if (candidate.name == value) {
      return candidate;
    }
  }

  final allowed = values.map((value) => value.name).join(', ');
  throw FormatException(
    '[$context] "$key" 값 "$value"는 지원하지 않습니다. 허용값: $allowed',
  );
}

Map<DeveloperPart, int> _readRequiredParts(
  Map<String, Object?> json, {
  required String context,
}) {
  final value = json['requiredParts'];
  if (value is! Map<String, Object?>) {
    throw FormatException('[$context] "requiredParts"는 객체여야 합니다.');
  }

  final result = <DeveloperPart, int>{};
  for (final entry in value.entries) {
    final part = _parseDeveloperPart(entry.key, context: context);
    final count = entry.value;
    if (count is! int) {
      throw FormatException('[$context] requiredParts.${entry.key}는 정수여야 합니다.');
    }
    result[part] = count;
  }
  return Map.unmodifiable(result);
}

DeveloperPart _parseDeveloperPart(String value, {required String context}) {
  for (final part in DeveloperPart.values) {
    if (part.name == value) {
      return part;
    }
  }

  final allowed = DeveloperPart.values.map((part) => part.name).join(', ');
  throw FormatException('[$context] 개발 파트 "$value"는 지원하지 않습니다. 허용값: $allowed');
}
