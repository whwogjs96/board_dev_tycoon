import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/models/developer.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/project.dart';
import '../../domain/models/project_difficulty.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/services/developer_trait_effect_calculator.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/services/production_flow_calculator.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import '../../domain/use_cases/incentive_use_case.dart';
import '../../domain/use_cases/start_project_use_case.dart';
import '../../domain/use_cases/terminate_operating_project_use_case.dart';
import '../core/formatters/compact_number_formatter.dart';
import 'projects_ui_state.dart';

class ProjectsViewModel extends ChangeNotifier {
  ProjectsViewModel(
    this._projectRepository,
    this._gameSessionRepository,
    this._startProjectUseCase,
    this._terminateOperatingProjectUseCase, {
    DeveloperRepository? developerRepository,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    GameLogService? gameLogService,
    ProductionFlowCalculator? productionFlowCalculator,
  }) : _developerRepository = developerRepository,
       _welfareEffectCalculator = welfareEffectCalculator,
       _developerTraitEffectCalculator = developerTraitEffectCalculator,
       _gameLogService = gameLogService,
       _productionFlowCalculator = productionFlowCalculator {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;
  final StartProjectUseCase _startProjectUseCase;
  final TerminateOperatingProjectUseCase _terminateOperatingProjectUseCase;
  final DeveloperRepository? _developerRepository;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final GameLogService? _gameLogService;
  final ProductionFlowCalculator? _productionFlowCalculator;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  ProjectsUiState _state = const ProjectsUiState.initial();
  List<Project> _projects = const [];
  bool _isLoading = false;
  bool _isDisposed = false;
  int _refreshVersion = 0;

  ProjectsUiState get state => _state;

  Future<void> loadProjects({bool forceRefresh = false}) async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _refreshVersion++;
    _state = const ProjectsUiState(status: ProjectsStatus.loading);
    _notifyListeners();

    try {
      _projects = await _projectRepository.getProjects(
        forceRefresh: forceRefresh,
      );
      await _rebuildLatestSuccessState();
    } on Object {
      if (!_isDisposed) {
        _state = const ProjectsUiState(
          status: ProjectsStatus.error,
          errorMessage: '프로젝트 데이터를 불러오지 못했습니다.',
        );
      }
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
    final refreshVersion = ++_refreshVersion;
    if (_state.status != ProjectsStatus.success) {
      return;
    }
    unawaited(_rebuildSuccessState(session, refreshVersion));
  }

  Future<void> _rebuildLatestSuccessState() async {
    while (!_isDisposed) {
      final refreshVersion = ++_refreshVersion;
      final didCommit = await _rebuildSuccessState(
        _gameSessionRepository.currentState,
        refreshVersion,
      );
      if (didCommit) {
        return;
      }
    }
  }

  Future<bool> _rebuildSuccessState(
    GameSessionState session,
    int refreshVersion,
  ) async {
    final operatingSummary = await _operatingSummary(session);
    final outsourceProjects = await Future.wait(
      _projects.whereType<OutsourceProject>().map(
        (project) => _mapOutsourceProject(project, session),
      ),
    );
    final productProjects = await Future.wait(
      _projects.whereType<ProductProject>().map(
        (project) => _mapProductProject(project, session),
      ),
    );
    final operatingProjects = await Future.wait(
      _projects
          .whereType<ProductProject>()
          .where((project) => session.runningProductCount(project.id) > 0)
          .map(
            (project) => _mapOperatingProject(
              project,
              session,
              session.runningProductCount(project.id),
              operatingSummary,
            ),
          ),
    );

    if (_isDisposed || refreshVersion != _refreshVersion) {
      return false;
    }
    _state = ProjectsUiState(
      status: ProjectsStatus.success,
      outsourceProjects: List.unmodifiable(outsourceProjects),
      productProjects: List.unmodifiable(productProjects),
      operatingProjects: List.unmodifiable(operatingProjects),
    );
    _notifyListeners();
    return true;
  }

  Future<ProjectListItemUiModel> _mapOperatingProject(
    ProductProject project,
    GameSessionState session,
    int count,
    _OperatingSummary summary,
  ) async {
    final calculator = _productionFlowCalculator;
    final flow = calculator == null
        ? null
        : await calculator.calculateOperatingProject(
            session,
            project,
            count,
            summary.flowSummary ?? await calculator.calculate(session),
          );
    final requiredMaintenance =
        flow?.requiredCode ??
        applyPercentReduction(
          project.maintenanceCodePerSecond * count,
          summary.maintenanceReductionPercent,
        );
    final actualIncome =
        flow?.operatingIncome ??
        summary.incomeFor(
          requiredCode: requiredMaintenance,
          potentialIncome: applyPercentBonus(
            project.incomePerSecond * count,
            summary.incomeBonusPercent,
          ),
          maintainedCode: summary.maintainedCodeFor(requiredMaintenance),
        );
    final maintainedCode =
        flow?.maintainedCode ?? summary.maintainedCodeFor(requiredMaintenance);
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
      efficiencyLabel: '수익 효율 ${summary.efficiencyPercent}%',
      actualRewardLabel: '실제 +${_formatNumber(actualIncome)}/s',
      maintenanceInputLabel:
          '유지 ${_formatNumber(maintainedCode)}/${_formatNumber(requiredMaintenance)} 코드/s',
      requirementsLabel: '동일 프로젝트 $count개 운영 중',
      requiresTeam: false,
      canStart: false,
      actionLabel: '운영 중',
      isActive: false,
      showAction: false,
      showTerminateOperation: true,
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _refreshVersion++;
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<ProjectListItemUiModel> _mapOutsourceProject(
    OutsourceProject project,
    GameSessionState session,
  ) async {
    final isBeginner = project.difficulty == ProjectDifficulty.beginner;
    final isActive = session.activeProjectId == project.id;
    final hasRequiredTeam = await _hasRequiredParts(project, session);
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

  Future<ProjectListItemUiModel> _mapProductProject(
    ProductProject project,
    GameSessionState session,
  ) async {
    final isActive = session.activeProjectId == project.id;
    final canStart = !isActive && await _hasRequiredParts(project, session);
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

  Future<_OperatingSummary> _operatingSummary(GameSessionState session) async {
    final calculator = _productionFlowCalculator;
    if (calculator != null) {
      return _OperatingSummary.fromFlow(await calculator.calculate(session));
    }
    if (session.runningProductCounts.isEmpty) {
      return const _OperatingSummary.empty();
    }

    final hiredDevelopers = await _hiredDevelopers(session);
    final maintenanceReductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    var requiredCode = 0;
    var potentialIncome = 0;
    for (final project in _projects.whereType<ProductProject>()) {
      final count = session.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      requiredCode += project.maintenanceCodePerSecond * count;
      potentialIncome += project.incomePerSecond * count;
    }
    requiredCode = applyPercentReduction(
      requiredCode,
      maintenanceReductionPercent,
    );
    potentialIncome = applyPercentBonus(potentialIncome, incomeBonusPercent);

    final producedCode = await _totalCodePerSecond(session, hiredDevelopers);
    return _OperatingSummary(
      requiredCode: requiredCode,
      potentialIncome: potentialIncome,
      producedCode: producedCode,
      maintenanceReductionPercent: maintenanceReductionPercent,
      incomeBonusPercent: incomeBonusPercent,
    );
  }

  Future<int> _totalCodePerSecond(
    GameSessionState session,
    List<Developer> hiredDevelopers,
  ) async {
    var total = 0;
    for (final developer in hiredDevelopers) {
      total += await _developerTraitEffectCalculator.codePerSecondFor(
        developer,
      );
    }
    final welfarePercent = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.developerCodePercent,
    );
    final welfareAdjusted = applyPercentBonus(total, welfarePercent);
    return applyPercentBonus(
      welfareAdjusted,
      _activeDeveloperCodePercent(session),
    );
  }

  Future<List<Developer>> _hiredDevelopers(GameSessionState session) async {
    final result = <Developer>[];
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository?.getDeveloperById(developerId);
      if (developer != null) {
        result.add(developer);
      }
    }
    return result;
  }

  int _activeDeveloperCodePercent(GameSessionState session) {
    var percent = 0;
    for (final activeIncentive in session.activeIncentives.values) {
      final item = incentiveItemById(activeIncentive.id);
      if (item == null) {
        continue;
      }
      percent = max(percent, item.developerCodePercent);
    }
    return percent;
  }

  String _requiredPartsLabel(Map<DeveloperPart, int> requiredParts) {
    return requiredParts.entries
        .map((entry) => '${_partLabel(entry.key)} ${entry.value}')
        .join(' · ');
  }

  Future<bool> _hasRequiredParts(
    Project project,
    GameSessionState session,
  ) async {
    if (project.requiredParts.isEmpty) {
      return true;
    }

    final availableParts = <DeveloperPart, int>{};
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository?.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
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

  String _formatNumber(int value) => formatCompactNumber(value);
}

class _OperatingSummary {
  const _OperatingSummary({
    required this.requiredCode,
    required this.potentialIncome,
    required this.producedCode,
    required this.maintenanceReductionPercent,
    required this.incomeBonusPercent,
  }) : flowSummary = null;

  const _OperatingSummary.empty()
    : requiredCode = 0,
      potentialIncome = 0,
      producedCode = 0,
      maintenanceReductionPercent = 0,
      incomeBonusPercent = 0,
      flowSummary = null;

  _OperatingSummary.fromFlow(ProductionFlowSummary flow)
    : requiredCode = flow.maintenanceRequiredCode,
      potentialIncome = flow.potentialIncome,
      producedCode = flow.producedCode,
      maintenanceReductionPercent = 0,
      incomeBonusPercent = 0,
      flowSummary = flow;

  final int requiredCode;
  final int potentialIncome;
  final int producedCode;
  final int maintenanceReductionPercent;
  final int incomeBonusPercent;
  final ProductionFlowSummary? flowSummary;

  int get maintainedCode => producedCode.clamp(0, requiredCode);

  int get efficiencyPercent {
    if (requiredCode <= 0) {
      return 100;
    }
    return (maintainedCode * 100) ~/ requiredCode;
  }

  int maintainedCodeFor(int projectRequiredCode) {
    if (requiredCode <= 0 || projectRequiredCode <= 0) {
      return 0;
    }
    if (maintainedCode >= requiredCode) {
      return projectRequiredCode;
    }
    return projectRequiredCode * maintainedCode ~/ requiredCode;
  }

  int incomeFor({
    required int requiredCode,
    required int potentialIncome,
    required int maintainedCode,
  }) {
    if (requiredCode <= 0 || maintainedCode >= requiredCode) {
      return potentialIncome;
    }
    return potentialIncome * maintainedCode ~/ requiredCode;
  }
}
