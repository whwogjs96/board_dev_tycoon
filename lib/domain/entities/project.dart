import 'package:dev_tycoon/domain/entities/employee.dart';

enum ProjectType {
  continuous, // 지속 프로젝트
  contract, // 외주 프로젝트
}

class Project {
  final String name;
  final ProjectType type;
  final double requiredCode;
  final double currentCode;
  final double reward;
  final bool isCompleted;
  final List<ProjectDeveloperRequirement> requirements;

  const Project({
    required this.name,
    required this.type,
    required this.requiredCode,
    required this.currentCode,
    required this.reward,
    this.requirements = const [],
    this.isCompleted = false,
  });

  Project copyWith({
    String? name,
    ProjectType? type,
    double? requiredCode,
    double? currentCode,
    double? reward,
    bool? isCompleted,
    List<ProjectDeveloperRequirement>? requirements,
  }) {
    return Project(
      name: name ?? this.name,
      type: type ?? this.type,
      requiredCode: requiredCode ?? this.requiredCode,
      currentCode: currentCode ?? this.currentCode,
      reward: reward ?? this.reward,
      isCompleted: isCompleted ?? this.isCompleted,
      requirements: requirements ?? this.requirements,
    );
  }

  double get progress => currentCode / requiredCode;

  bool meetsRequirements(List<EmployeeInfo> employees) {
    if (requirements.isEmpty) {
      return true;
    }
    return unmetRequirements(employees).isEmpty;
  }

  List<ProjectDeveloperRequirement> unmetRequirements(
    List<EmployeeInfo> employees,
  ) {
    if (requirements.isEmpty) {
      return const [];
    }
    final List<ProjectDeveloperRequirement> missing = [];
    for (final requirement in requirements) {
      final totalCount = employees
          .where((employee) {
            return employee.type == requirement.type &&
                employee.level.rank >= requirement.minimumLevel.rank;
          })
          .fold<int>(0, (prev, element) => prev + element.count);

      if (totalCount < requirement.minimumCount) {
        missing.add(requirement);
      }
    }
    return missing;
  }
}

class ProjectDeveloperRequirement {
  final DeveloperType type;
  final DeveloperLevel minimumLevel;
  final int minimumCount;

  const ProjectDeveloperRequirement({
    required this.type,
    required this.minimumLevel,
    required this.minimumCount,
  });
}
