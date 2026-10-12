import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/active_event_definition.dart';
import '../../domain/models/active_event_effect.dart';
import '../../domain/models/developer.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/project.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/repositories/active_event_repository.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../../domain/services/active_event_effect_calculator.dart';
import '../../domain/services/developer_trait_effect_calculator.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/services/production_flow_calculator.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import '../../domain/use_cases/active_event_use_cases.dart';
import '../../domain/use_cases/write_code_use_case.dart';
import '../core/formatters/average_rate_formatter.dart';
import '../core/formatters/compact_number_formatter.dart';
import 'workspace_ui_state.dart';

class WorkspaceViewModel extends ChangeNotifier {
  WorkspaceViewModel(
    this._projectRepository,
    this._developerRepository,
    this._welfareRepository,
    this._gameSessionRepository,
    this._writeCodeUseCase, {
    ActiveEventRepository? activeEventRepository,
    AcceptActiveEventUseCase? acceptActiveEventUseCase,
    DismissActiveEventUseCase? dismissActiveEventUseCase,
    RecordActivePlayUseCase? recordActivePlayUseCase,
    ActiveEventEffectCalculator activeEventEffectCalculator =
        const NoActiveEventEffectCalculator(),
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    GameLogService? gameLogService,
    ProductionFlowCalculator? productionFlowCalculator,
  }) : _activeEventRepository = activeEventRepository,
       _acceptActiveEventUseCase = acceptActiveEventUseCase,
       _dismissActiveEventUseCase = dismissActiveEventUseCase,
       _recordActivePlayUseCase = recordActivePlayUseCase,
       _activeEventEffectCalculator = activeEventEffectCalculator,
       _welfareEffectCalculator = welfareEffectCalculator,
       _developerTraitEffectCalculator = developerTraitEffectCalculator,
       _gameLogService = gameLogService,
       _productionFlowCalculator = productionFlowCalculator {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
    unawaited(_refresh(_gameSessionRepository.currentState));
  }

  final ProjectRepository _projectRepository;
  final DeveloperRepository _developerRepository;
  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;
  final WriteCodeUseCase _writeCodeUseCase;
  final ActiveEventRepository? _activeEventRepository;
  final AcceptActiveEventUseCase? _acceptActiveEventUseCase;
  final DismissActiveEventUseCase? _dismissActiveEventUseCase;
  final RecordActivePlayUseCase? _recordActivePlayUseCase;
  final ActiveEventEffectCalculator _activeEventEffectCalculator;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final GameLogService? _gameLogService;
  final ProductionFlowCalculator? _productionFlowCalculator;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  Timer? _eventCountdownTimer;
  WorkspaceUiState _state = const WorkspaceUiState.loading();
  bool _isProcessingWrites = false;
  bool _isDisposed = false;
  int _pendingClicks = 0;
  int _clickBonusRemainderPercent = 0;
  int _refreshVersion = 0;
  String? _noticeMessage;

  WorkspaceUiState get state => _state;

  void writeCode() {
    if (_state.activeProject == null) {
      return;
    }
    _recordActivePlayUseCase?.recordClick();
    _pendingClicks += 1;
    if (!_isProcessingWrites) {
      unawaited(_processPendingCode());
    }
  }

  void dismissNotice() {
    if (_noticeMessage == null) {
      return;
    }
    _noticeMessage = null;
    _state = WorkspaceUiState(
      status: _state.status,
      codeFlow: _state.codeFlow,
      activeProject: _state.activeProject,
      pendingEvent: _state.pendingEvent,
      activeEventLabels: _state.activeEventLabels,
      errorMessage: _state.errorMessage,
    );
    _notifyListeners();
  }

  Future<void> acceptActiveEvent() async {
    final result = await _acceptActiveEventUseCase?.execute();
    if (result == null) {
      return;
    }

    if (result.isAccepted && result.event != null) {
      _noticeMessage = '${result.event!.name} 효과가 시작되었습니다.';
      _gameLogService?.add(
        category: GameLogCategory.company,
        title: '활동 이벤트 수락',
        message: '${result.event!.name} 효과가 적용되었습니다.',
      );
    } else if (result.status == AcceptActiveEventStatus.expired) {
      _noticeMessage = '이벤트 기회가 지나갔습니다.';
    }
    await _refresh(_gameSessionRepository.currentState);
  }

  void dismissActiveEvent() {
    _dismissActiveEventUseCase?.execute();
    unawaited(_refresh(_gameSessionRepository.currentState));
  }

  Future<void> _processPendingCode() async {
    _isProcessingWrites = true;
    try {
      while (_pendingClicks > 0 && !_isDisposed) {
        final clicks = _pendingClicks;
        _pendingClicks = 0;
        final amount = await _manualClickCodeAmount(clicks);
        final result = await _writeCodeUseCase.execute(amount: amount);
        if (result.isCompleted && result.project != null) {
          _noticeMessage = result.rewardMoney > 0
              ? '${result.project!.name} 완료 · ${_formatNumber(result.rewardMoney)} 획득'
              : '${result.project!.name} 개발 완료';
          _gameLogService?.add(
            category: GameLogCategory.project,
            title: '${result.project!.name} 완료',
            message: result.rewardMoney > 0
                ? '${_formatNumber(result.rewardMoney)}원을 획득했습니다.'
                : '운영 프로젝트가 추가되었습니다.',
          );
        }
        await _refresh(_gameSessionRepository.currentState);
      }
    } finally {
      _isProcessingWrites = false;
    }
  }

  Future<int> _manualClickCodeAmount(int clicks) async {
    final bonusPercent = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.clickCodePercent,
    );
    final traitBonusPercent = await _developerTraitEffectCalculator
        .totalClickCodePercent(await _hiredDevelopers(session: null));
    final eventBonusPercent = await _activeEventEffectCalculator.totalPercent(
      ActiveEventEffectType.clickCodePercent,
    );
    final totalPercent = bonusPercent + traitBonusPercent + eventBonusPercent;
    if (totalPercent <= 0) {
      return clicks;
    }

    final totalBonusPercent =
        _clickBonusRemainderPercent + totalPercent * clicks;
    final bonusCode = totalBonusPercent ~/ 100;
    _clickBonusRemainderPercent = totalBonusPercent % 100;
    return clicks + bonusCode;
  }

  void _onSessionChanged(GameSessionState session) {
    unawaited(_refresh(session));
  }

  Future<void> _refresh(GameSessionState session) async {
    final refreshVersion = ++_refreshVersion;
    final activeProjectId = session.activeProjectId;
    final codeFlow = await _mapCodeFlow(session);
    final pendingEvent = await _mapPendingEvent(session);
    final activeEventLabels = await _mapActiveEventLabels(session);
    if (_isDisposed || refreshVersion != _refreshVersion) {
      return;
    }

    if (activeProjectId == null) {
      _state = WorkspaceUiState(
        status: WorkspaceStatus.success,
        codeFlow: codeFlow,
        pendingEvent: pendingEvent,
        activeEventLabels: activeEventLabels,
        noticeMessage: _noticeMessage,
      );
      _syncEventCountdownTimer();
      _notifyListeners();
      return;
    }

    try {
      final project = await _projectRepository.getProjectById(activeProjectId);
      if (_isDisposed || refreshVersion != _refreshVersion) {
        return;
      }
      if (project == null) {
        _state = const WorkspaceUiState(
          status: WorkspaceStatus.error,
          errorMessage: '진행 중인 프로젝트 데이터를 찾지 못했습니다.',
        );
      } else {
        _state = WorkspaceUiState(
          status: WorkspaceStatus.success,
          codeFlow: codeFlow,
          activeProject: _mapActiveProject(project, session),
          pendingEvent: pendingEvent,
          activeEventLabels: activeEventLabels,
          noticeMessage: _noticeMessage,
        );
      }
    } on Object {
      if (_isDisposed || refreshVersion != _refreshVersion) {
        return;
      }
      _state = const WorkspaceUiState(
        status: WorkspaceStatus.error,
        errorMessage: '작업실 데이터를 불러오지 못했습니다.',
      );
    }
    _syncEventCountdownTimer();
    _notifyListeners();
  }

  /// 이벤트 남은 시간은 게임 상태가 바뀌지 않아도 흘러야 하므로, 이벤트가 있는 동안만 1초마다 다시 계산한다.
  void _syncEventCountdownTimer() {
    final hasEvent =
        _state.pendingEvent != null || _state.activeEventLabels.isNotEmpty;
    if (!hasEvent || _isDisposed) {
      _eventCountdownTimer?.cancel();
      _eventCountdownTimer = null;
      return;
    }
    _eventCountdownTimer ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_refreshEventCountdown()),
    );
  }

  Future<void> _refreshEventCountdown() async {
    final refreshVersion = _refreshVersion;
    final session = _gameSessionRepository.currentState;
    final pendingEvent = await _mapPendingEvent(session);
    final activeEventLabels = await _mapActiveEventLabels(session);
    if (_isDisposed || refreshVersion != _refreshVersion) {
      return;
    }
    _state = WorkspaceUiState(
      status: _state.status,
      codeFlow: _state.codeFlow,
      activeProject: _state.activeProject,
      pendingEvent: pendingEvent,
      activeEventLabels: activeEventLabels,
      noticeMessage: _state.noticeMessage,
      errorMessage: _state.errorMessage,
    );
    _syncEventCountdownTimer();
    _notifyListeners();
  }

  ActiveProjectUiModel _mapActiveProject(
    Project project,
    GameSessionState session,
  ) {
    return ActiveProjectUiModel(
      id: project.id,
      name: project.name,
      categoryLabel: project is OutsourceProject ? '외주' : '개발',
      gradeLabel: project.grade.name.toUpperCase(),
      progress: session.progressFor(project.id),
      requiredCode: project.requiredCode,
      rewardLabel: switch (project) {
        OutsourceProject() => '완료 보상 ${_formatNumber(project.rewardMoney)}',
        ProductProject() =>
          '완료 후 +${_formatNumber(project.incomePerSecond)}/s · 유지 ${_formatNumber(project.maintenanceCodePerSecond)} 코드/s',
      },
    );
  }

  Future<CodeFlowUiModel> _mapCodeFlow(GameSessionState session) async {
    final flow = await _productionFlow(session);
    final shortage = flow.maintenanceShortageCode;

    return CodeFlowUiModel(
      productionLabel: '${_formatNumber(flow.producedCode)}/s',
      maintenanceLabel: flow.maintenanceRequiredCode > 0
          ? '${_formatNumber(flow.maintainedCode)}/${_formatNumber(flow.maintenanceRequiredCode)}/s'
          : '0/s',
      projectInputLabel: '${_formatNumber(flow.projectInputCode)}/s',
      incomeLabel: '+${_formatNumber(flow.operatingIncome)}/s',
      payrollExpenseLabel:
          '-${formatAveragePerSecond(flow.payrollSalary, periodSeconds: flow.payrollPeriodSeconds)}',
      welfareExpenseLabel: '-${_formatNumber(flow.welfareExpense)}/s',
      netIncomeLabel: formatSignedAveragePerSecond(
        flow.netIncomeNumerator,
        periodSeconds: flow.payrollPeriodSeconds,
      ),
      statusLabel: shortage > 0 ? '부족 ${_formatNumber(shortage)}/s' : '안정',
      isStable: shortage <= 0,
    );
  }

  Future<ProductionFlowSummary> _productionFlow(
    GameSessionState session,
  ) async {
    final calculator = _productionFlowCalculator;
    if (calculator != null) {
      return calculator.calculate(session);
    }
    final production = await _totalCodePerSecond(session);
    final maintenance = await _totalMaintenanceCodePerSecond(session);
    final maintainedCode = production.clamp(0, maintenance);
    final income = await _operatingIncome(session, maintainedCode, maintenance);
    final payrollSalary = await _totalPayrollSalary(session);
    final welfareExpense = await _welfareExpensePerSecond(session);
    return ProductionFlowSummary(
      producedCode: production,
      maintenanceRequiredCode: maintenance,
      maintainedCode: maintainedCode,
      projectInputCode: production - maintainedCode,
      potentialIncome: income,
      operatingIncome: income,
      payrollSalary: payrollSalary,
      welfareExpense: welfareExpense,
    );
  }

  Future<int> _totalCodePerSecond(GameSessionState session) async {
    var total = 0;
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      total += await _developerTraitEffectCalculator.codePerSecondFor(
        developer,
      );
    }
    final bonusPercent = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.developerCodePercent,
    );
    final eventBonusPercent = await _activeEventEffectCalculator.totalPercent(
      ActiveEventEffectType.developerCodePercent,
    );
    return applyPercentBonus(total, bonusPercent + eventBonusPercent);
  }

  Future<ActiveEventUiModel?> _mapPendingEvent(GameSessionState session) async {
    final repository = _activeEventRepository;
    final pending = session.pendingActiveEvent;
    if (repository == null || pending == null) {
      return null;
    }

    final definition = await repository.getActiveEventById(
      pending.definitionId,
    );
    if (definition == null) {
      return null;
    }
    // 수락 제한이 지난 이벤트는 정리 전이라도 카드를 숨긴다.
    final remaining = pending.expiresAt.difference(DateTime.now().toUtc());
    if (remaining <= Duration.zero) {
      return null;
    }
    final remainingSeconds = _ceilSeconds(remaining).clamp(1, 999);
    return ActiveEventUiModel(
      id: definition.id,
      name: definition.name,
      description: definition.description,
      effectLabel: _effectLabel(definition),
      remainingLabel: '${remainingSeconds}s',
    );
  }

  Future<List<String>> _mapActiveEventLabels(GameSessionState session) async {
    final repository = _activeEventRepository;
    if (repository == null || session.activeEvents.isEmpty) {
      return const [];
    }

    final now = DateTime.now().toUtc();
    final labels = <String>[];
    for (final event in session.activeEvents.values) {
      if (event.isExpiredAt(now)) {
        continue;
      }
      final definition = await repository.getActiveEventById(
        event.definitionId,
      );
      if (definition == null) {
        continue;
      }
      final remainingSeconds = _ceilSeconds(
        event.endsAt.difference(now),
      ).clamp(1, 999);
      labels.add('${definition.name} ${remainingSeconds}s');
    }
    return List.unmodifiable(labels);
  }

  int _ceilSeconds(Duration duration) =>
      (duration.inMilliseconds + 999) ~/ 1000;

  String _effectLabel(ActiveEventDefinition definition) {
    return definition.effects
        .map((effect) {
          final sign = effect.value >= 0 ? '+' : '';
          final label = switch (effect.type) {
            ActiveEventEffectType.clickCodePercent => '클릭 코드',
            ActiveEventEffectType.developerCodePercent => '개발자 코드',
          };
          return '$label $sign${effect.value}%';
        })
        .join(' · ');
  }

  Future<int> _totalMaintenanceCodePerSecond(GameSessionState session) async {
    if (session.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(session: session);
    var total = 0;
    for (final product in products) {
      final count = session.runningProductCount(product.id);
      if (count <= 0) {
        continue;
      }
      total += product.maintenanceCodePerSecond * count;
    }
    final reductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    return applyPercentReduction(total, reductionPercent);
  }

  Future<int> _operatingIncome(
    GameSessionState session,
    int maintainedCode,
    int maintenance,
  ) async {
    if (session.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(session: session);
    var potentialIncome = 0;
    for (final product in products) {
      final count = session.runningProductCount(product.id);
      if (count <= 0) {
        continue;
      }
      potentialIncome += product.incomePerSecond * count;
    }
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    potentialIncome = applyPercentBonus(potentialIncome, incomeBonusPercent);
    if (maintenance <= 0 || maintainedCode >= maintenance) {
      return potentialIncome;
    }
    return potentialIncome * maintainedCode ~/ maintenance;
  }

  Future<int> _totalPayrollSalary(GameSessionState session) async {
    var totalSalary = 0;
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      totalSalary += await _developerTraitEffectCalculator.salaryFor(developer);
    }
    return totalSalary;
  }

  Future<List<Developer>> _hiredDevelopers({
    required GameSessionState? session,
  }) async {
    final state = session ?? _gameSessionRepository.currentState;
    final result = <Developer>[];
    for (final developerId in state.hiredDeveloperIds) {
      final developer =
          state.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer != null) {
        result.add(developer);
      }
    }
    return result;
  }

  Future<int> _welfareExpensePerSecond(GameSessionState session) async {
    if (session.activeWelfareItemIds.isEmpty) {
      return 0;
    }
    final items = await _welfareRepository.getWelfareItems();
    var total = 0;
    for (final item in items) {
      if (session.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  String _formatNumber(int value) => formatCompactNumber(value);

  @override
  void dispose() {
    _isDisposed = true;
    _eventCountdownTimer?.cancel();
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
}
