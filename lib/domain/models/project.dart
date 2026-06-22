import 'developer_part.dart';
import 'project_difficulty.dart';
import 'project_grade.dart';
import 'project_type.dart';

sealed class Project {
  Project({
    required this.id,
    required this.name,
    required this.description,
    required this.grade,
    required this.requiredCode,
    Map<DeveloperPart, int> requiredParts = const {},
  }) : requiredParts = Map.unmodifiable(requiredParts) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '프로젝트 ID는 비어 있을 수 없습니다.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', '프로젝트 이름은 비어 있을 수 없습니다.');
    }
    if (requiredCode <= 0) {
      throw ArgumentError.value(
        requiredCode,
        'requiredCode',
        '필요 코드는 0보다 커야 합니다.',
      );
    }

    for (final entry in requiredParts.entries) {
      if (entry.value <= 0) {
        throw ArgumentError.value(
          entry.value,
          'requiredParts[${entry.key.name}]',
          '필요 개발자 수는 0보다 커야 합니다.',
        );
      }
    }
  }

  final String id;
  final String name;
  final String description;
  final ProjectGrade grade;
  final int requiredCode;
  final Map<DeveloperPart, int> requiredParts;

  ProjectType get type;

  int requiredCountFor(DeveloperPart part) => requiredParts[part] ?? 0;
}

final class OutsourceProject extends Project {
  OutsourceProject({
    required super.id,
    required super.name,
    required super.description,
    required super.grade,
    required super.requiredCode,
    required this.difficulty,
    required this.rewardMoney,
    super.requiredParts,
  }) {
    if (rewardMoney <= 0) {
      throw ArgumentError.value(
        rewardMoney,
        'rewardMoney',
        '외주 완료 보상은 0보다 커야 합니다.',
      );
    }
    if (difficulty == ProjectDifficulty.beginner && requiredParts.isNotEmpty) {
      throw ArgumentError.value(
        requiredParts,
        'requiredParts',
        '초급 외주는 개발 파트 조건을 가질 수 없습니다.',
      );
    }
  }

  final ProjectDifficulty difficulty;
  final int rewardMoney;

  @override
  ProjectType get type => ProjectType.outsource;

  bool get canStartWithoutDevelopers =>
      difficulty == ProjectDifficulty.beginner;
}

final class ProductProject extends Project {
  ProductProject({
    required super.id,
    required super.name,
    required super.description,
    required super.grade,
    required super.requiredCode,
    required this.incomePerSecond,
    required this.maintenanceCodePerSecond,
    required super.requiredParts,
  }) {
    if (incomePerSecond <= 0) {
      throw ArgumentError.value(
        incomePerSecond,
        'incomePerSecond',
        '초당 수익은 0보다 커야 합니다.',
      );
    }
    if (maintenanceCodePerSecond <= 0) {
      throw ArgumentError.value(
        maintenanceCodePerSecond,
        'maintenanceCodePerSecond',
        '초당 유지 코드는 0보다 커야 합니다.',
      );
    }
    if (requiredParts.isEmpty) {
      throw ArgumentError.value(
        requiredParts,
        'requiredParts',
        '개발 프로젝트는 최소 하나의 개발 파트가 필요합니다.',
      );
    }
  }

  final int incomePerSecond;
  final int maintenanceCodePerSecond;

  @override
  ProjectType get type => ProjectType.product;
}
