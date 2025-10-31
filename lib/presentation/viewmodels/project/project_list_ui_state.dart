import 'package:flutter/material.dart';

// Kotlin의 Sealed Class와 유사한 역할을 하는 추상 클래스
abstract class ProjectType {
  const ProjectType();
}

// 외주 프로젝트 타입: 한 번에 큰 돈을 받음
class OutsourcingProject extends ProjectType {
  final int lumpSumReward;

  const OutsourcingProject({required this.lumpSumReward});
}

// 사내 프로젝트 타입: 지속적으로 돈을 받음
class InHouseProject extends ProjectType {
  final int continuousReward;

  const InHouseProject({required this.continuousReward});
}

// 프로젝트 목록의 개별 아이템을 나타내는 UI 상태 클래스
class ProjectListUiState {
  final String projectName;
  final ProjectType type;
  final IconData projectIcon;
  final String projectDescription;
  final int amountOfCodeNeeded;
  final bool isAvailable;
  final List<String> requirements;
  final List<String> unmetRequirements;

  const ProjectListUiState({
    required this.projectName,
    required this.type,
    required this.projectIcon,
    required this.projectDescription,
    required this.amountOfCodeNeeded,
    required this.isAvailable,
    this.requirements = const [],
    this.unmetRequirements = const [],
  });
}
