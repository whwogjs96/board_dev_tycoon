import 'package:flutter/material.dart';
import 'project_viewmodel.dart';
import 'project_list_ui_state.dart';

class ProjectViewModelImpl extends ProjectViewModel {
  List<ProjectListUiState> _projects = [];

  @override
  List<ProjectListUiState> get projects => _projects;

  @override
  void loadProjects() {
    _projects = [
      const ProjectListUiState(
        projectName: '웹사이트 개발',
        type: OutsourcingProject(lumpSumReward: 50000),
        projectIcon: Icons.web,
        projectDescription: '기업 웹사이트 개발 프로젝트입니다.',
        amountOfCodeNeeded: 15000,
      ),
      const ProjectListUiState(
        projectName: '모바일 앱 개발',
        type: OutsourcingProject(lumpSumReward: 80000),
        projectIcon: Icons.phone_android,
        projectDescription: 'iOS/Android 크로스 플랫폼 앱 개발',
        amountOfCodeNeeded: 25000,
      ),
      const ProjectListUiState(
        projectName: '내부 관리 시스템',
        type: InHouseProject(continuousReward: 5000),
        projectIcon: Icons.business,
        projectDescription: '회사 내부 업무 관리 시스템 구축',
        amountOfCodeNeeded: 10000,
      ),
      const ProjectListUiState(
        projectName: '데이터 분석 도구',
        type: InHouseProject(continuousReward: 3000),
        projectIcon: Icons.analytics,
        projectDescription: '비즈니스 데이터 분석 및 시각화 도구',
        amountOfCodeNeeded: 8000,
      ),
    ];
    notifyListeners();
  }

  @override
  void addProject(ProjectListUiState project) {
    _projects.add(project);
    notifyListeners();
  }

  @override
  void removeProject(String projectName) {
    _projects.removeWhere((project) => project.projectName == projectName);
    notifyListeners();
  }
} 