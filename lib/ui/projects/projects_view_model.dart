import 'package:flutter/foundation.dart';

import '../../data/repositories/project_repository.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/models/project.dart';
import '../../domain/models/project_difficulty.dart';
import 'projects_ui_state.dart';

class ProjectsViewModel extends ChangeNotifier {
  ProjectsViewModel(this._projectRepository);

  final ProjectRepository _projectRepository;

  ProjectsUiState _state = const ProjectsUiState.initial();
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
      final projects = await _projectRepository.getProjects(
        forceRefresh: forceRefresh,
      );
      final outsourceProjects = projects
          .whereType<OutsourceProject>()
          .map(_mapOutsourceProject)
          .toList(growable: false);
      final productProjects = projects
          .whereType<ProductProject>()
          .map(_mapProductProject)
          .toList(growable: false);

      _state = ProjectsUiState(
        status: ProjectsStatus.success,
        outsourceProjects: List.unmodifiable(outsourceProjects),
        productProjects: List.unmodifiable(productProjects),
      );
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

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  ProjectListItemUiModel _mapOutsourceProject(OutsourceProject project) {
    final isBeginner = project.difficulty == ProjectDifficulty.beginner;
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
    );
  }

  ProjectListItemUiModel _mapProductProject(ProductProject project) {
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
    );
  }

  String _requiredPartsLabel(Map<DeveloperPart, int> requiredParts) {
    return requiredParts.entries
        .map((entry) => '${_partLabel(entry.key)} ${entry.value}')
        .join(' · ');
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
