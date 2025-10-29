import 'package:flutter/material.dart';

import '../../../domain/entities/employee.dart';
import '../../../domain/entities/project.dart' as domain;
import '../../../domain/repositories/employee_repository.dart';
import 'project_viewmodel.dart';
import 'project_list_ui_state.dart';

class ProjectViewModelImpl extends ProjectViewModel {
  ProjectViewModelImpl(this._employeeRepository) {
    _employeeChangeListener = (_, __) => _rebuildProjects();
    _employeeRepository.addChangeListener(_employeeChangeListener);
  }

  final EmployeeRepository _employeeRepository;
  late final EmployeeChangeListener _employeeChangeListener;
  final List<_ProjectDefinition> _projectDefinitions =
      _buildProjectDefinitions();
  final List<ProjectListUiState> _extraProjects = [];

  List<ProjectListUiState> _projects = [];

  @override
  List<ProjectListUiState> get projects => _projects;

  @override
  void loadProjects() {
    _rebuildProjects();
  }

  @override
  void addProject(ProjectListUiState project) {
    _extraProjects.add(project);
    _rebuildProjects();
  }

  @override
  void removeProject(String projectName) {
    _extraProjects.removeWhere((project) => project.projectName == projectName);
    _rebuildProjects();
  }

  void _rebuildProjects() {
    final employeeList = _employeeRepository.getEmployeeList();
    _projects =
        _projectDefinitions
            .map((definition) => _mapToUiState(definition, employeeList))
            .toList()
          ..addAll(_extraProjects);
    notifyListeners();
  }

  ProjectListUiState _mapToUiState(
    _ProjectDefinition definition,
    List<EmployeeInfo> employeeList,
  ) {
    final unmetRequirements = definition.project.unmetRequirements(
      employeeList,
    );
    final isAvailable = unmetRequirements.isEmpty;
    final requirementDescriptions = definition.project.requirements
        .map(_formatRequirement)
        .toList(growable: false);
    final unmetDescriptions = unmetRequirements
        .map(_formatRequirement)
        .toList(growable: false);

    return ProjectListUiState(
      projectName: definition.project.name,
      type: definition.rewards,
      projectIcon: definition.icon,
      projectDescription: definition.description,
      amountOfCodeNeeded: definition.project.requiredCode.toInt(),
      isAvailable: isAvailable,
      requirements: requirementDescriptions,
      unmetRequirements: unmetDescriptions,
    );
  }

  String _formatRequirement(domain.ProjectDeveloperRequirement requirement) {
    final developerName = requirement.type.displayName;
    final levelName = requirement.minimumLevel.displayName;
    final count = requirement.minimumCount;
    return '$developerName 개발자 $levelName 이상 $count명';
  }

  @override
  void dispose() {
    _employeeRepository.removeChangeListener(_employeeChangeListener);
    super.dispose();
  }
}

class _ProjectDefinition {
  final domain.Project project;
  final ProjectType rewards;
  final IconData icon;
  final String description;

  const _ProjectDefinition({
    required this.project,
    required this.rewards,
    required this.icon,
    required this.description,
  });
}

List<_ProjectDefinition> _buildProjectDefinitions() {
  return [
    _ProjectDefinition(
      project: domain.Project(
        name: '웹사이트 개발',
        type: domain.ProjectType.contract,
        requiredCode: 15000,
        currentCode: 0,
        reward: 50000,
      ),
      rewards: const OutsourcingProject(lumpSumReward: 50000),
      icon: Icons.web,
      description: '기업 웹사이트 개발 프로젝트입니다.',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: '안드로이드 전용 앱 개발',
        type: domain.ProjectType.contract,
        requiredCode: 20000,
        currentCode: 0,
        reward: 60000,
        requirements: const [
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.android,
            minimumLevel: DeveloperLevel.junior,
            minimumCount: 1,
          ),
        ],
      ),
      rewards: const OutsourcingProject(lumpSumReward: 60000),
      icon: Icons.android,
      description: '안드로이드 플랫폼 전용 모바일 앱 개발',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: 'iOS 전용 앱 개발',
        type: domain.ProjectType.contract,
        requiredCode: 20000,
        currentCode: 0,
        reward: 60000,
        requirements: const [
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.ios,
            minimumLevel: DeveloperLevel.junior,
            minimumCount: 1,
          ),
        ],
      ),
      rewards: const OutsourcingProject(lumpSumReward: 60000),
      icon: Icons.phone_iphone,
      description: 'iOS 플랫폼 전용 모바일 앱 개발',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: '모바일 앱 개발',
        type: domain.ProjectType.contract,
        requiredCode: 25000,
        currentCode: 0,
        reward: 80000,
        requirements: const [
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.android,
            minimumLevel: DeveloperLevel.junior,
            minimumCount: 1,
          ),
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.ios,
            minimumLevel: DeveloperLevel.junior,
            minimumCount: 1,
          ),
        ],
      ),
      rewards: const OutsourcingProject(lumpSumReward: 80000),
      icon: Icons.phone_android,
      description: 'iOS/Android 크로스 플랫폼 앱 개발',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: '데이터 분석 도구',
        type: domain.ProjectType.continuous,
        requiredCode: 8000,
        currentCode: 0,
        reward: 3000,
        requirements: const [
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.backend,
            minimumLevel: DeveloperLevel.senior,
            minimumCount: 1,
          ),
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.dba,
            minimumLevel: DeveloperLevel.senior,
            minimumCount: 1,
          ),
        ],
      ),
      rewards: const InHouseProject(continuousReward: 3000),
      icon: Icons.analytics,
      description: '비즈니스 데이터 분석 및 시각화 도구',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: '데이터 처리 프로젝트',
        type: domain.ProjectType.continuous,
        requiredCode: 12000,
        currentCode: 0,
        reward: 4000,
        requirements: const [
          domain.ProjectDeveloperRequirement(
            type: DeveloperType.dba,
            minimumLevel: DeveloperLevel.junior,
            minimumCount: 1,
          ),
        ],
      ),
      rewards: const InHouseProject(continuousReward: 4000),
      icon: Icons.storage,
      description: '대규모 데이터 파이프라인 구축 및 유지보수',
    ),
    _ProjectDefinition(
      project: domain.Project(
        name: '내부 관리 시스템',
        type: domain.ProjectType.continuous,
        requiredCode: 10000,
        currentCode: 0,
        reward: 5000,
      ),
      rewards: const InHouseProject(continuousReward: 5000),
      icon: Icons.business,
      description: '회사 내부 업무 관리 시스템 구축',
    ),
  ];
}
