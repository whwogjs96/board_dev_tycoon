import 'package:dev_tycoon/domain/entities/developer.dart';

enum ProjectType {
  continuous,   // 지속 프로젝트
  contract,     // 외주 프로젝트
}

class Project {
  final String name;
  final ProjectType type;
  final double requiredCode;
  final double currentCode;
  final double reward;
  final bool isCompleted;
  final DeveloperType developerType;
  
  const Project({
    required this.name,
    required this.type,
    required this.requiredCode,
    required this.currentCode,
    required this.reward,
    required this.developerType,
    this.isCompleted = false,
  });
  
  Project copyWith({
    String? name,
    ProjectType? type,
    double? requiredCode,
    double? currentCode,
    double? reward,
    bool? isCompleted,
    developerType
  }) {
    return Project(
      name: name ?? this.name,
      type: type ?? this.type,
      requiredCode: requiredCode ?? this.requiredCode,
      currentCode: currentCode ?? this.currentCode,
      reward: reward ?? this.reward,
      isCompleted: isCompleted ?? this.isCompleted,
      developerType: developerType ?? this.developerType,
    );
  }
  
  double get progress => currentCode / requiredCode;
} 