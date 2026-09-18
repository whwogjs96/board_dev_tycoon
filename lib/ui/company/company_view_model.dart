import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/equipment_item.dart';
import '../../domain/models/developer.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/incentive_item.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/models/welfare_item.dart';
import '../../domain/models/welfare_shutdown_priority.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/equipment_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../../domain/services/developer_trait_effect_calculator.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/services/production_flow_calculator.dart';
import '../../domain/services/unlock_condition_evaluator.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import '../../domain/use_cases/equipment_use_cases.dart';
import '../../domain/use_cases/incentive_use_case.dart';
import '../../domain/use_cases/welfare_activation_use_case.dart';
import '../../domain/use_cases/welfare_purchase_use_case.dart';
import '../../domain/use_cases/welfare_shutdown_priority_use_case.dart';
import '../core/formatters/average_rate_formatter.dart';
import '../core/formatters/compact_number_formatter.dart';
import 'company_ui_state.dart';

class CompanyViewModel extends ChangeNotifier {
  CompanyViewModel(
    this._welfareRepository,
    this._equipmentRepository,
    this._developerRepository,
    this._projectRepository,
    this._unlockConditionEvaluator,
    this._gameSessionRepository,
    this._purchaseWelfareUseCase,
    this._activateWelfareUseCase,
    this._deactivateWelfareUseCase,
    this._setWelfareShutdownPriorityUseCase,
    this._purchaseEquipmentUseCase,
    this._activateEquipmentUseCase,
    this._deactivateEquipmentUseCase,
    this._upgradeEquipmentUseCase,
    this._grantIncentiveUseCase, {
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    GameLogService? gameLogService,
    ProductionFlowCalculator? productionFlowCalculator,
  }) : _developerTraitEffectCalculator = developerTraitEffectCalculator,
       _gameLogService = gameLogService,
       _productionFlowCalculator = productionFlowCalculator,
       _session = _gameSessionRepository.currentState {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final WelfareRepository _welfareRepository;
  final EquipmentRepository _equipmentRepository;
  final DeveloperRepository _developerRepository;
  final ProjectRepository _projectRepository;
  final UnlockConditionEvaluator _unlockConditionEvaluator;
  final GameSessionRepository _gameSessionRepository;
  final PurchaseWelfareUseCase _purchaseWelfareUseCase;
  final ActivateWelfareUseCase _activateWelfareUseCase;
  final DeactivateWelfareUseCase _deactivateWelfareUseCase;
  final SetWelfareShutdownPriorityUseCase _setWelfareShutdownPriorityUseCase;
  final PurchaseEquipmentUseCase _purchaseEquipmentUseCase;
  final ActivateEquipmentUseCase _activateEquipmentUseCase;
  final DeactivateEquipmentUseCase _deactivateEquipmentUseCase;
  final UpgradeEquipmentUseCase _upgradeEquipmentUseCase;
  final GrantIncentiveUseCase _grantIncentiveUseCase;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final GameLogService? _gameLogService;
  final ProductionFlowCalculator? _productionFlowCalculator;

  late GameSessionState _session;
  late final StreamSubscription<GameSessionState> _sessionSubscription;
  CompanyUiState _state = const CompanyUiState.initial();
  List<WelfareItem> _welfareItems = const [];
  List<EquipmentItem> _equipmentItems = const [];
  bool _isLoading = false;
  bool _isDisposed = false;
  int _refreshVersion = 0;

  CompanyUiState get state => _state;

  Future<void> loadCompany({bool forceRefresh = false}) async {
    if (_isLoading) {
      return;
    }
    if (!forceRefresh && _state.status == CompanyStatus.success) {
      return;
    }

    _isLoading = true;
    _refreshVersion++;
    _state = const CompanyUiState(status: CompanyStatus.loading);
    _notifyListeners();

    try {
      _welfareItems = await _welfareRepository.getWelfareItems(
        forceRefresh: forceRefresh,
      );
      _equipmentItems = await _equipmentRepository.getEquipmentItems(
        forceRefresh: forceRefresh,
      );
      await _rebuildLatestSuccessState();
    } on Object {
      if (!_isDisposed) {
        _state = const CompanyUiState(
          status: CompanyStatus.error,
          errorMessage: '복지 데이터를 불러오지 못했습니다.',
        );
      }
    } finally {
      _isLoading = false;
      _notifyListeners();
    }
  }

  Future<void> retry() => loadCompany(forceRefresh: true);

  Future<PurchaseWelfareResult> purchaseWelfare(String welfareItemId) async {
    final result = await _purchaseWelfareUseCase.execute(welfareItemId);
    _setNotice(_purchaseMessage(result));
    if (result.status == PurchaseWelfareStatus.purchased) {
      _gameLogService?.add(
        category: GameLogCategory.welfare,
        title: '${result.item?.name ?? '복지'} 구매',
        message: '복지 점수와 유지비 항목에 추가되었습니다.',
      );
    }
    return result;
  }

  Future<ActivateWelfareResult> activateWelfare(String welfareItemId) async {
    final result = await _activateWelfareUseCase.execute(welfareItemId);
    _setNotice(_activateMessage(result));
    if (result.status == ActivateWelfareStatus.activated) {
      _gameLogService?.add(
        category: GameLogCategory.welfare,
        title: '${result.item?.name ?? '복지'} 활성화',
        message: '유지비 차감 대상에 포함되었습니다.',
      );
    }
    return result;
  }

  Future<DeactivateWelfareResult> deactivateWelfare(
    String welfareItemId,
  ) async {
    final result = await _deactivateWelfareUseCase.execute(welfareItemId);
    _setNotice(_deactivateMessage(result));
    if (result.status == DeactivateWelfareStatus.deactivated) {
      _gameLogService?.add(
        category: GameLogCategory.welfare,
        title: '${result.item?.name ?? '복지'} 비활성화',
        message: '유지비 차감 대상에서 제외되었습니다.',
      );
    }
    return result;
  }

  SetWelfareShutdownPriorityResult setShutdownPriority(
    String welfareItemId,
    WelfareShutdownPriority priority,
  ) {
    final result = _setWelfareShutdownPriorityUseCase.execute(
      welfareItemId,
      priority,
    );
    _setNotice(result.isUpdated ? '비활성화 우선순위를 변경했습니다.' : '구매한 복지만 설정할 수 있습니다.');
    return result;
  }

  Future<PurchaseEquipmentResult> purchaseEquipment(
    String equipmentItemId,
  ) async {
    final result = await _purchaseEquipmentUseCase.execute(equipmentItemId);
    _setNotice(_purchaseEquipmentMessage(result));
    if (result.status == PurchaseEquipmentStatus.purchased) {
      _gameLogService?.add(
        category: GameLogCategory.equipment,
        title: '${result.item?.name ?? '장비'} 구매',
        message: '장비 관리 목록에 추가되었습니다.',
      );
    }
    return result;
  }

  Future<ActivateEquipmentResult> activateEquipment(
    String equipmentItemId,
  ) async {
    final result = await _activateEquipmentUseCase.execute(equipmentItemId);
    _setNotice(_activateEquipmentMessage(result));
    if (result.status == ActivateEquipmentStatus.activated) {
      _gameLogService?.add(
        category: GameLogCategory.equipment,
        title: '${result.item?.name ?? '장비'} 활성화',
        message: '장비 효과가 적용되었습니다.',
      );
    }
    return result;
  }

  Future<DeactivateEquipmentResult> deactivateEquipment(
    String equipmentItemId,
  ) async {
    final result = await _deactivateEquipmentUseCase.execute(equipmentItemId);
    _setNotice(_deactivateEquipmentMessage(result));
    if (result.status == DeactivateEquipmentStatus.deactivated) {
      _gameLogService?.add(
        category: GameLogCategory.equipment,
        title: '${result.item?.name ?? '장비'} 비활성화',
        message: '장비 효과 적용이 중단되었습니다.',
      );
    }
    return result;
  }

  Future<UpgradeEquipmentResult> upgradeEquipment(
    String equipmentItemId,
  ) async {
    final result = await _upgradeEquipmentUseCase.execute(equipmentItemId);
    _setNotice(_upgradeEquipmentMessage(result));
    if (result.status == UpgradeEquipmentStatus.upgraded) {
      _gameLogService?.add(
        category: GameLogCategory.equipment,
        title: '${result.item?.name ?? '장비'} 업그레이드',
        message: '장비 레벨이 상승했습니다.',
      );
    }
    return result;
  }

  GrantIncentiveResult grantIncentive(String incentiveId) {
    final result = _grantIncentiveUseCase.execute(incentiveId);
    _setNotice(_grantIncentiveMessage(result));
    if (result.status == GrantIncentiveStatus.granted) {
      _gameLogService?.add(
        category: GameLogCategory.incentive,
        title: '${result.item?.name ?? '인센티브'} 지급',
        message: '개발자 코드 생산 버프가 적용되었습니다.',
      );
    }
    return result;
  }

  void _onSessionChanged(GameSessionState session) {
    _session = session;
    final refreshVersion = ++_refreshVersion;
    if (_state.status == CompanyStatus.success) {
      unawaited(_rebuildSuccessState(session, refreshVersion));
    }
  }

  Future<void> _rebuildLatestSuccessState() async {
    while (!_isDisposed) {
      final refreshVersion = ++_refreshVersion;
      final didCommit = await _rebuildSuccessState(_session, refreshVersion);
      if (didCommit) {
        return;
      }
    }
  }

  Future<bool> _rebuildSuccessState(
    GameSessionState session,
    int refreshVersion,
  ) async {
    final currentNetIncome = await _netIncomeForState(session);
    final nextState = CompanyUiState(
      status: CompanyStatus.success,
      welfareItems: List.unmodifiable(
        await Future.wait(
          _welfareItems.map(
            (item) => _mapWelfareItem(
              item,
              session: session,
              currentNetIncome: currentNetIncome,
            ),
          ),
        ),
      ),
      equipmentItems: List.unmodifiable(
        await Future.wait(
          _equipmentItems.map((item) => _mapEquipmentItem(item, session)),
        ),
      ),
      incentiveItems: List.unmodifiable(
        _grantIncentiveUseCase.items.map(
          (item) => _mapIncentiveItem(item, session),
        ),
      ),
      activeEffectSummaryLabels: _activeEffectSummaryLabels(session),
      equipmentSummaryEffectLabels: _activeEquipmentSummaryEffectLabels(
        session,
      ),
      currentNetIncome: currentNetIncome.wholeValue,
      currentNetIncomeLabel: currentNetIncome.label,
      totalWelfareScoreLabel: _formatNumber(session.welfareScore),
      totalUpkeepCostLabel: _formatNumber(_activeUpkeepCostPerSecond(session)),
      activeEquipmentCountLabel: _formatNumber(
        session.activeEquipmentItemIds.length,
      ),
      totalEquipmentLevelLabel: _formatNumber(
        _totalOwnedEquipmentLevel(session),
      ),
      noticeMessage: _state.noticeMessage,
    );

    if (_isDisposed || refreshVersion != _refreshVersion) {
      return false;
    }
    _state = nextState;
    _notifyListeners();
    return true;
  }

  Future<EquipmentItemUiModel> _mapEquipmentItem(
    EquipmentItem item,
    GameSessionState session,
  ) async {
    final isOwned = session.ownedEquipmentItemIds.contains(item.id);
    final isActive = session.activeEquipmentItemIds.contains(item.id);
    final unlockResult = await _unlockConditionEvaluator.evaluate(
      item.unlockConditionIds,
      session,
    );
    final level = isOwned ? (session.equipmentLevels[item.id] ?? 1) : 0;
    final isMaxLevel = isOwned && level >= item.maxLevel;
    final upgradeCost = isOwned ? item.upgradeCostForLevel(level) : 0;
    return EquipmentItemUiModel(
      id: item.id,
      name: item.name,
      description: item.description,
      purchaseCostLabel: _formatNumber(item.purchaseCost),
      upgradeCostLabel: isMaxLevel ? '최대' : _formatNumber(upgradeCost),
      levelLabel: isOwned
          ? 'Lv.$level / ${item.maxLevel}'
          : 'Lv.0 / ${item.maxLevel}',
      purchaseCost: item.purchaseCost,
      upgradeCost: upgradeCost,
      currentLevel: level,
      effectLabels: List.unmodifiable(
        item.effects.map(
          (effect) => _effectLabel(effect, level: _levelOrOne(level)),
        ),
      ),
      currentEffectLabels: List.unmodifiable(
        isActive
            ? item.effects.map((effect) => _effectLabel(effect, level: level))
            : const <String>[],
      ),
      nextLevelEffectLabels: List.unmodifiable(
        isOwned && !isMaxLevel
            ? item.effects.map(
                (effect) => _effectLabel(effect, level: level + 1),
              )
            : const <String>[],
      ),
      activationDeltaLabels: List.unmodifiable(
        !isActive
            ? item.effects.map(
                (effect) => _effectLabel(effect, level: _levelOrOne(level)),
              )
            : const <String>[],
      ),
      isOwned: isOwned,
      isActive: isActive,
      isUnlocked: unlockResult.isUnlocked,
      canPurchase:
          !isOwned &&
          unlockResult.isUnlocked &&
          session.money >= item.purchaseCost,
      unlockConditionLabels: unlockResult.unmetConditionLabels,
      canUpgrade: isOwned && !isMaxLevel && session.money >= upgradeCost,
      isMaxLevel: isMaxLevel,
    );
  }

  Future<WelfareItemUiModel> _mapWelfareItem(
    WelfareItem item, {
    required GameSessionState session,
    required _NetIncomeRate currentNetIncome,
  }) async {
    final isOwned = session.ownedWelfareItemIds.contains(item.id);
    final isActive = session.activeWelfareItemIds.contains(item.id);
    final unlockResult = await _unlockConditionEvaluator.evaluate(
      item.unlockConditionIds,
      session,
    );
    final priority =
        session.welfareShutdownPriorities[item.id] ??
        WelfareShutdownPriority.normal;
    final activationNetIncome = isActive || !isOwned
        ? currentNetIncome
        : await _activationNetIncome(item, session);
    return WelfareItemUiModel(
      id: item.id,
      name: item.name,
      description: item.description,
      purchaseCostLabel: _formatNumber(item.purchaseCost),
      welfareScoreLabel: _formatNumber(item.welfareScore),
      upkeepCostLabel: _formatNumber(item.upkeepCostPerSecond),
      activationNetIncome: activationNetIncome.wholeValue,
      activationNetIncomeLabel: activationNetIncome.label,
      activationMakesDeficit: !isActive && activationNetIncome.isNegative,
      effectLabels: List.unmodifiable(item.effects.map(_effectLabel)),
      activeEffectLabels: List.unmodifiable(
        isActive
            ? [
                '복지 +${_formatNumber(item.welfareScore)}',
                '유지비 -${_formatNumber(item.upkeepCostPerSecond)}/s',
                ...item.effects.map(_effectLabel),
              ]
            : const <String>[],
      ),
      activationDeltaLabels: List.unmodifiable([
        '복지 +${_formatNumber(item.welfareScore)}',
        '유지비 -${_formatNumber(item.upkeepCostPerSecond)}/s',
        ...item.effects.map(_effectLabel),
      ]),
      isOwned: isOwned,
      isActive: isActive,
      isUnlocked: unlockResult.isUnlocked,
      canPurchase:
          !isOwned &&
          unlockResult.isUnlocked &&
          session.money >= item.purchaseCost,
      unlockConditionLabels: unlockResult.unmetConditionLabels,
      shutdownPriority: priority,
      shutdownPriorityLabel: _priorityLabel(priority),
    );
  }

  IncentiveItemUiModel _mapIncentiveItem(
    IncentiveItem item,
    GameSessionState session,
  ) {
    final active = session.activeIncentives[item.id];
    return IncentiveItemUiModel(
      id: item.id,
      name: item.name,
      description: item.description,
      costLabel: _formatNumber(item.cost),
      durationLabel: _formatDuration(item.durationSeconds),
      effectLabel: '개발자 코드 +${item.developerCodePercent}%',
      remainingTimeLabel: active == null
          ? ''
          : _formatDuration(active.remainingSeconds),
      isActive: active != null,
      canGrant: session.money >= item.cost,
    );
  }

  int _activeUpkeepCostPerSecond(GameSessionState session) {
    var total = 0;
    for (final item in _welfareItems) {
      if (session.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  int _totalOwnedEquipmentLevel(GameSessionState session) {
    var total = 0;
    for (final equipmentId in session.ownedEquipmentItemIds) {
      total += session.equipmentLevels[equipmentId] ?? 1;
    }
    return total;
  }

  List<String> _activeEquipmentSummaryEffectLabels(GameSessionState session) {
    final totals = <WelfareEffectType, int>{};
    for (final item in _equipmentItems) {
      if (!session.activeEquipmentItemIds.contains(item.id)) {
        continue;
      }
      final level = session.equipmentLevels[item.id] ?? 1;
      for (final effect in item.effects) {
        totals.update(
          effect.type,
          (value) => value + effect.value * level,
          ifAbsent: () => effect.value * level,
        );
      }
    }
    return List.unmodifiable(
      totals.entries.map(
        (entry) =>
            _effectLabel(WelfareEffect(type: entry.key, value: entry.value)),
      ),
    );
  }

  List<String> _activeEffectSummaryLabels(GameSessionState session) {
    final totals = <WelfareEffectType, int>{};
    for (final item in _welfareItems) {
      if (!session.activeWelfareItemIds.contains(item.id)) {
        continue;
      }
      for (final effect in item.effects) {
        totals.update(
          effect.type,
          (value) => value + effect.value,
          ifAbsent: () => effect.value,
        );
      }
    }
    for (final item in _equipmentItems) {
      if (!session.activeEquipmentItemIds.contains(item.id)) {
        continue;
      }
      final level = session.equipmentLevels[item.id] ?? 1;
      for (final effect in item.effects) {
        totals.update(
          effect.type,
          (value) => value + effect.value * level,
          ifAbsent: () => effect.value * level,
        );
      }
    }
    return List.unmodifiable(
      totals.entries.map(
        (entry) =>
            _effectLabel(WelfareEffect(type: entry.key, value: entry.value)),
      ),
    );
  }

  Future<_NetIncomeRate> _activationNetIncome(
    WelfareItem item,
    GameSessionState session,
  ) {
    final nextActiveWelfareItemIds = {...session.activeWelfareItemIds, item.id};
    final nextState = session.copyWith(
      activeWelfareItemIds: nextActiveWelfareItemIds,
      welfareScore: _welfareScoreForActiveWelfare(nextActiveWelfareItemIds),
    );
    return _netIncomeForState(nextState);
  }

  int _welfareScoreForActiveWelfare(Set<String> activeWelfareItemIds) {
    var total = 0;
    for (final item in _welfareItems) {
      if (activeWelfareItemIds.contains(item.id)) {
        total += item.welfareScore;
      }
    }
    return total;
  }

  Future<_NetIncomeRate> _netIncomeForState(GameSessionState state) async {
    final calculator = _productionFlowCalculator;
    if (calculator != null) {
      return _NetIncomeRate.fromFlow(await calculator.calculate(state));
    }
    final production = await _totalCodePerSecond(state);
    final maintenance = await _totalMaintenanceCodePerSecond(state);
    final maintainedCode = production.clamp(0, maintenance);
    final income = await _operatingIncome(state, maintainedCode, maintenance);
    final payrollSalary = await _totalPayrollSalary(state);
    final welfareExpense = _welfareExpensePerSecond(state);
    final flow = ProductionFlowSummary(
      producedCode: production,
      maintenanceRequiredCode: maintenance,
      maintainedCode: maintainedCode,
      projectInputCode: production - maintainedCode,
      potentialIncome: income,
      operatingIncome: income,
      payrollSalary: payrollSalary,
      welfareExpense: welfareExpense,
    );
    return _NetIncomeRate.fromFlow(flow);
  }

  Future<int> _totalCodePerSecond(GameSessionState state) async {
    var total = 0;
    for (final developer in await _hiredDevelopers(state)) {
      total += await _developerTraitEffectCalculator.codePerSecondFor(
        developer,
      );
    }
    final bonusPercent = _effectTotal(
      WelfareEffectType.developerCodePercent,
      state,
    );
    return applyPercentBonus(total, bonusPercent);
  }

  Future<int> _totalMaintenanceCodePerSecond(GameSessionState state) async {
    if (state.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(state);
    var total = 0;
    for (final project in products) {
      final count = state.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      total += project.maintenanceCodePerSecond * count;
    }
    final reductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    return applyPercentReduction(total, reductionPercent);
  }

  Future<int> _operatingIncome(
    GameSessionState state,
    int maintainedCode,
    int maintenance,
  ) async {
    if (state.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(state);
    var potentialIncome = 0;
    for (final project in products) {
      final count = state.runningProductCount(project.id);
      if (count <= 0) {
        continue;
      }
      potentialIncome += project.incomePerSecond * count;
    }
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    potentialIncome = applyPercentBonus(potentialIncome, incomeBonusPercent);
    if (maintenance <= 0 || maintainedCode >= maintenance) {
      return potentialIncome;
    }
    return potentialIncome * maintainedCode ~/ maintenance;
  }

  Future<int> _totalPayrollSalary(GameSessionState state) async {
    var totalSalary = 0;
    for (final developer in await _hiredDevelopers(state)) {
      totalSalary += await _developerTraitEffectCalculator.salaryFor(developer);
    }
    return totalSalary;
  }

  Future<List<Developer>> _hiredDevelopers(GameSessionState state) async {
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

  int _welfareExpensePerSecond(GameSessionState state) {
    var total = 0;
    for (final item in _welfareItems) {
      if (state.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  int _effectTotal(WelfareEffectType type, GameSessionState state) {
    var total = 0;
    for (final item in _welfareItems) {
      if (!state.activeWelfareItemIds.contains(item.id)) {
        continue;
      }
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value;
        }
      }
    }
    for (final item in _equipmentItems) {
      if (!state.activeEquipmentItemIds.contains(item.id)) {
        continue;
      }
      final level = state.equipmentLevels[item.id] ?? 1;
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value * level;
        }
      }
    }
    return total;
  }

  String _purchaseMessage(PurchaseWelfareResult result) {
    return switch (result.status) {
      PurchaseWelfareStatus.purchased => '${result.item?.name ?? '복지'} 구매 완료',
      PurchaseWelfareStatus.notFound => '복지를 찾지 못했습니다.',
      PurchaseWelfareStatus.alreadyOwned => '이미 구매한 복지입니다.',
      PurchaseWelfareStatus.locked =>
        '아직 해금되지 않았습니다: ${result.unmetConditionLabels.join(', ')}',
      PurchaseWelfareStatus.notEnoughMoney => '구매 비용이 부족합니다.',
    };
  }

  String _activateMessage(ActivateWelfareResult result) {
    return switch (result.status) {
      ActivateWelfareStatus.activated => '${result.item?.name ?? '복지'} 활성화 완료',
      ActivateWelfareStatus.notFound => '복지를 찾지 못했습니다.',
      ActivateWelfareStatus.notOwned => '구매한 복지만 활성화할 수 있습니다.',
      ActivateWelfareStatus.alreadyActive => '이미 활성화된 복지입니다.',
    };
  }

  String _deactivateMessage(DeactivateWelfareResult result) {
    return switch (result.status) {
      DeactivateWelfareStatus.deactivated =>
        '${result.item?.name ?? '복지'} 비활성화 완료',
      DeactivateWelfareStatus.notFound => '복지를 찾지 못했습니다.',
      DeactivateWelfareStatus.notActive => '활성화된 복지가 아닙니다.',
    };
  }

  String _purchaseEquipmentMessage(PurchaseEquipmentResult result) {
    return switch (result.status) {
      PurchaseEquipmentStatus.purchased => '${result.item?.name ?? '장비'} 구매 완료',
      PurchaseEquipmentStatus.notFound => '장비를 찾지 못했습니다.',
      PurchaseEquipmentStatus.alreadyOwned => '이미 구매한 장비입니다.',
      PurchaseEquipmentStatus.locked =>
        '아직 해금되지 않았습니다: ${result.unmetConditionLabels.join(', ')}',
      PurchaseEquipmentStatus.notEnoughMoney => '구매 비용이 부족합니다.',
    };
  }

  String _activateEquipmentMessage(ActivateEquipmentResult result) {
    return switch (result.status) {
      ActivateEquipmentStatus.activated =>
        '${result.item?.name ?? '장비'} 활성화 완료',
      ActivateEquipmentStatus.notFound => '장비를 찾지 못했습니다.',
      ActivateEquipmentStatus.notOwned => '구매한 장비만 활성화할 수 있습니다.',
      ActivateEquipmentStatus.alreadyActive => '이미 활성화된 장비입니다.',
    };
  }

  String _deactivateEquipmentMessage(DeactivateEquipmentResult result) {
    return switch (result.status) {
      DeactivateEquipmentStatus.deactivated =>
        '${result.item?.name ?? '장비'} 비활성화 완료',
      DeactivateEquipmentStatus.notFound => '장비를 찾지 못했습니다.',
      DeactivateEquipmentStatus.notActive => '활성화된 장비가 아닙니다.',
    };
  }

  String _upgradeEquipmentMessage(UpgradeEquipmentResult result) {
    return switch (result.status) {
      UpgradeEquipmentStatus.upgraded =>
        '${result.item?.name ?? '장비'} 업그레이드 완료',
      UpgradeEquipmentStatus.notFound => '장비를 찾지 못했습니다.',
      UpgradeEquipmentStatus.notOwned => '구매한 장비만 업그레이드할 수 있습니다.',
      UpgradeEquipmentStatus.maxLevel => '이미 최대 레벨입니다.',
      UpgradeEquipmentStatus.notEnoughMoney => '업그레이드 비용이 부족합니다.',
    };
  }

  String _grantIncentiveMessage(GrantIncentiveResult result) {
    return switch (result.status) {
      GrantIncentiveStatus.granted => '${result.item?.name ?? '인센티브'} 적용 완료',
      GrantIncentiveStatus.notFound => '인센티브를 찾지 못했습니다.',
      GrantIncentiveStatus.notEnoughMoney => '인센티브 비용이 부족합니다.',
    };
  }

  String _priorityLabel(WelfareShutdownPriority priority) {
    return switch (priority) {
      WelfareShutdownPriority.early => '먼저 끔',
      WelfareShutdownPriority.normal => '기본',
      WelfareShutdownPriority.protected => '보호',
    };
  }

  String _effectLabel(WelfareEffect effect, {int level = 1}) {
    final value = effect.value * level;
    return switch (effect.type) {
      WelfareEffectType.developerCodePercent => '개발자 코드 +$value%',
      WelfareEffectType.payrollDebtSpeedPercent => '체불 누적 -$value%',
      WelfareEffectType.candidateHighGradeChancePercent => '고급 후보 확률 +$value%',
      WelfareEffectType.clickCodePercent => '클릭 코드 +$value%',
      WelfareEffectType.resignationCountdownPercent => '퇴사 카운트다운 +$value%',
      WelfareEffectType.hireCapacity => '최대 고용 +$value명',
    };
  }

  int _levelOrOne(int level) => level <= 0 ? 1 : level;

  void _setNotice(String message) {
    _state = CompanyUiState(
      status: _state.status,
      welfareItems: _state.welfareItems,
      equipmentItems: _state.equipmentItems,
      incentiveItems: _state.incentiveItems,
      activeEffectSummaryLabels: _state.activeEffectSummaryLabels,
      equipmentSummaryEffectLabels: _state.equipmentSummaryEffectLabels,
      currentNetIncome: _state.currentNetIncome,
      currentNetIncomeLabel: _state.currentNetIncomeLabel,
      totalWelfareScoreLabel: _state.totalWelfareScoreLabel,
      totalUpkeepCostLabel: _state.totalUpkeepCostLabel,
      activeEquipmentCountLabel: _state.activeEquipmentCountLabel,
      totalEquipmentLevelLabel: _state.totalEquipmentLevelLabel,
      errorMessage: _state.errorMessage,
      noticeMessage: message,
    );
    _notifyListeners();
  }

  String _formatNumber(int value) => formatCompactNumber(value);

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes <= 0) {
      return '$seconds초';
    }
    return '$minutes분 ${seconds.toString().padLeft(2, '0')}초';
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
}

final class _NetIncomeRate {
  const _NetIncomeRate({
    required this.wholeValue,
    required this.numerator,
    required this.periodSeconds,
  });

  factory _NetIncomeRate.fromFlow(ProductionFlowSummary flow) {
    return _NetIncomeRate(
      wholeValue: flow.netIncome,
      numerator: flow.netIncomeNumerator,
      periodSeconds: flow.payrollPeriodSeconds,
    );
  }

  final int wholeValue;
  final int numerator;
  final int periodSeconds;

  bool get isNegative => numerator < 0;
  String get label =>
      formatSignedAveragePerSecond(numerator, periodSeconds: periodSeconds);
}
