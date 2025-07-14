import 'package:flutter/material.dart';

class InternalProject {
  final String id;
  final String name;
  final String description;
  final int currentIncome;
  final int requiredCode;
  final int codeImprovementLevel;
  final int featureUpgradeLevel;

  const InternalProject({
    required this.id,
    required this.name,
    required this.description,
    required this.currentIncome,
    required this.requiredCode,
    required this.codeImprovementLevel,
    required this.featureUpgradeLevel,
  });

  InternalProject copyWith({
    String? id,
    String? name,
    String? description,
    int? currentIncome,
    int? requiredCode,
    int? codeImprovementLevel,
    int? featureUpgradeLevel,
  }) {
    return InternalProject(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      currentIncome: currentIncome ?? this.currentIncome,
      requiredCode: requiredCode ?? this.requiredCode,
      codeImprovementLevel: codeImprovementLevel ?? this.codeImprovementLevel,
      featureUpgradeLevel: featureUpgradeLevel ?? this.featureUpgradeLevel,
    );
  }
}

abstract class MyProjectViewModel extends ChangeNotifier {
  List<InternalProject> get internalProjects;
  
  void loadInternalProjects();
  void upgradeCodeImprovement(String projectId);
  void upgradeFeatureAddition(String projectId);
} 