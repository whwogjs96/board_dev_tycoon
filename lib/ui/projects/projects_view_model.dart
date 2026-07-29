import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/developer_part.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/project.dart';
import '../../domain/models/project_difficulty.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/use_cases/start_project_use_case.dart';
import '../../domain/use_cases/terminate_operating_project_use_case.dart';
import 'projects_ui_state.dart';

class ProjectsViewModel extends ChangeNotifier {
  ProjectsViewModel(
    this._projectRepository,
    this._gameSessionRepository,
    this._startProjectUseCase,
    this._terminateOperatingProjectUseCase, {
    GameLogService? gameLogService,
  }) : _gameLogService = gameLogService {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;
  final StartProjectUseCase _startProjectUseCase;
  final TerminateOperatingProjectUseCase _terminateOperatingProjectUseCase;
  final GameLogService? _gameLogService;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  ProjectsUiState _state = const ProjectsUiState.initial();
  List<Project> _projects = const [];
  bool _isLoading = false;
  bool _isDisposed = false;

  ProjectsUiState get state => _state;

  Future<void> loadProjects({bool forceRefresh = false}) async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _state = const ProjectsUiState(status: ProjectsStatus.loading);
    _notifyListeners();

    try {
      _projects = await _projectRepository.getProjects(
        forceRefresh: forceRefresh,
      );
      _rebuildSuccessState(_gameSessionRepository.currentState);
    } on Object {
      _state = const ProjectsUiState(
        status: ProjectsStatus.error,
        errorMessage: '프로젝트 데이터를 불러오지 못했습니다.',
      );
    } finally {
      _isLoading = false;
      _notifyListeners();
    }
  }

  Future<void> retry() => loadProjects(forceRefresh: true);

  Future<bool> startProject(String projectId) async {
    final result = await _startProjectUseCase.execute(projectId);
    if (result.isStarted) {
      final project = await _projectRepository.getProjectById(projectId);
      _gameLogService?.add(
        category: GameLogCategory.project,
        title: '${project?.name ?? '프로젝트'} 시작',
        message: project is OutsourceProject
            ? '외주 프로젝트를 수주했습니다.'
            : '개발 프로젝트를 시작했습니다.',
      );
    }
    return result.isStarted;
  }

  Future<bool> terminateOperatingProject(String projectId) async {
    final result = await _terminateOperatingProjectUseCase.execute(projectId);
    if (result.isTerminated) {
      final project = await _projectRepository.getProjectById(projectId);
      _gameLogService?.add(
        category: GameLogCategory.project,
        title: '${project?.name ?? '프로젝트'} 운영 종료',
        message: '운영 중인 개발 프로젝트 1개를 종료했습니다.',
      );
    }
    return result.isTerminated;
  }

  void _onSessionChanged(GameSessionState session) {
    if (_state.status != ProjectsStatus.success) {
      return;
    }
    _rebuildSuccessState(session);
    _notifyListeners();
  }

  void _rebuildSuccessState(GameSessionState session) {
    final outsourceProjects = _projects
        .whereType<OutsourceProject>()
        .map((project) => _mapOutsourceProject(project, session))
        .toList(growable: false);
    final productProjects = _projects
        .whereType<ProductProject>()
        .map((project) => _mapProductProject(project, session))
        .toList(growable: false);
    final operatingProjects = _projects
        .whereType<ProductProject>()
        .where((project) => session.runningProductCount(project.id) > 0)
        .map(
          (project) => _mapOperatingProject(
            project,
            session.runningProductCount(project.id),
          ),
        )
        .toList(growable: false);

    _state = ProjectsUiState(
      status: ProjectsStatus.success,
      outsourceProjects: List.unmodifiable(outsourceProjects),
      productProjects: List.unmodifiable(productProjects),
      operatingProjects: List.unmodifiable(operatingProjects),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  ProjectListItemUiModel _mapOutsourceProject(
    OutsourceProject project,
    GameSessionState session,
  ) {
    final isBeginner = project.difficulty == ProjectDifficulty.beginner;
    final isActive = session.activeProjectId == project.id;
    final hasRequiredTeam = _hasRequiredParts(project, session);
    final canStart = !isActive && (isBeginner || hasRequiredTeam);
    final completionCount = session.outsourceCompletionCount(project.id);
    return ProjectListItemUiModel(
      id: project.id,
      name: project.name,
      description: project.description,
      gradeLabel: project.grade.name.toUpperCase(),
      categoryLabel: '외주',
      badgeLabel: _difficultyLabel(project.difficulty),
      requiredCodeLabel: '필요 코드 ${_formatNumber(project.requiredCode)}',
      primaryRewardLabel: '완료 보상 ${_formatNumber(project.rewardMoney)}',
      requirementsLabel: isBeginner
          ? '직원 없이 가능 · 플레이어 직접 작업'
          : _requiredPartsLabel(project.requiredParts),
      requiresTeam: !isBeginner,
      canStart: canStart,
      actionLabel: isActive
          ? '진행 중'
          : (canStart ? (completionCount > 0 ? '다시 수주' : '수주하기') : '팀 필요'),
      isActive: isActive,
      countLabel: completionCount > 0 ? '완료 $completionCount회' : null,
    );
  }

  ProjectListItemUiModel _mapProductProject(
    ProductProject project,
    GameSessionState session,
  ) {
    final isActive = session.activeProjectId == project.id;
    final canStart = !isActive && _hasRequiredParts(project, session);
    return ProjectListItemUiModel(
      id: project.id,
      name: project.name,
      description: project.description,
      gradeLabel: project.grade.name.toUpperCase(),
      categoryLabel: '개발',
      badgeLabel: '지속 수익',
      requiredCodeLabel: '필요 코드 ${_formatNumber(project.requiredCode)}',
      primaryRewardLabel: '수익 +${_formatNumber(project.incomePerSecond)}/s',
      secondaryRewardLabel:
          '유지 ${_formatNumber(project.maintenanceCodePerSecond)} 코드/s',
      requirementsLabel: _requiredPartsLabel(project.requiredParts),
      requiresTeam: true,
      canStart: canStart,
      actionLabel: isActive ? '진행 중' : (canStart ? '개발 시작' : '팀 필요'),
      isActive: isActive,
    );
  }

  ProjectListItemUiModel _mapOperatingProject(
    ProductProject project,
    int count,
  ) {
    return ProjectListItemUiModel(
      id: project.id,
      name: project.name,
      description: project.description,
      gradeLabel: project.grade.name.toUpperCase(),
      categoryLabel: '운영',
      badgeLabel: '$count개 운영',
      requiredCodeLabel: '개별 수익 +${_formatNumber(project.incomePerSecond)}/s',
      primaryRewardLabel:
          '총 수익 +${_formatNumber(project.incomePerSecond * count)}/s',
      secondaryRewardLabel:
          '총 유지 ${_formatNumber(project.maintenanceCodePerSecond * count)} 코드/s',
      requirementsLabel: '동일 프로젝트 $count개 운영 중',
      requiresTeam: false,
      canStart: false,
      actionLabel: '운영 중',
      isActive: false,
      showAction: false,
      showTerminateOperation: true,
    );
  }

  String _requiredPartsLabel(Map<DeveloperPart, int> requiredParts) {
    return requiredParts.entries
        .map((entry) => '${_partLabel(entry.key)} ${entry.value}')
        .join(' · ');
  }

  bool _hasRequiredParts(Project project, GameSessionState session) {
    if (project.requiredParts.isEmpty) {
      return true;
    }

    final availableParts = <DeveloperPart, int>{};
    for (final developer in session.hiredDevelopers.values) {
      for (final part in developer.parts) {
        availableParts.update(part, (count) => count + 1, ifAbsent: () => 1);
      }
    }

    for (final requirement in project.requiredParts.entries) {
      if ((availableParts[requirement.key] ?? 0) < requirement.value) {
        return false;
      }
    }
    return true;
  }

  String _partLabel(DeveloperPart part) {
    return switch (part) {
      DeveloperPart.android => 'Android',
      DeveloperPart.ios => 'iOS',
      DeveloperPart.web => '웹',
      DeveloperPart.server => '서버',
    };
  }

  String _difficultyLabel(ProjectDifficulty difficulty) {
    return switch (difficulty) {
      ProjectDifficulty.beginner => '초급',
      ProjectDifficulty.normal => '일반',
      ProjectDifficulty.advanced => '고급',
      ProjectDifficulty.expert => '전문가',
      ProjectDifficulty.special => '특급',
    };
  }

  String _formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }
}
