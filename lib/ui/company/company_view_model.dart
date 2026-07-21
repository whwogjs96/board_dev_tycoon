import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/game_session_state.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/models/welfare_item.dart';
import '../../domain/models/welfare_shutdown_priority.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../../domain/use_cases/welfare_activation_use_case.dart';
import '../../domain/use_cases/welfare_purchase_use_case.dart';
import '../../domain/use_cases/welfare_shutdown_priority_use_case.dart';
import 'company_ui_state.dart';

class CompanyViewModel extends ChangeNotifier {
  CompanyViewModel(
    this._welfareRepository,
    this._gameSessionRepository,
    this._purchaseWelfareUseCase,
    this._activateWelfareUseCase,
    this._deactivateWelfareUseCase,
    this._setWelfareShutdownPriorityUseCase,
  ) : _session = _gameSessionRepository.currentState {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;
  final PurchaseWelfareUseCase _purchaseWelfareUseCase;
  final ActivateWelfareUseCase _activateWelfareUseCase;
  final DeactivateWelfareUseCase _deactivateWelfareUseCase;
  final SetWelfareShutdownPriorityUseCase _setWelfareShutdownPriorityUseCase;

  late GameSessionState _session;
  late final StreamSubscription<GameSessionState> _sessionSubscription;
  CompanyUiState _state = const CompanyUiState.initial();
  List<WelfareItem> _welfareItems = const [];
  bool _isLoading = false;
  bool _isDisposed = false;

  CompanyUiState get state => _state;

  Future<void> loadCompany({bool forceRefresh = false}) async {
    if (_isLoading) {
      return;
    }
    if (!forceRefresh && _state.status == CompanyStatus.success) {
      return;
    }

    _isLoading = true;
    _state = const CompanyUiState(status: CompanyStatus.loading);
    _notifyListeners();

    try {
      _welfareItems = await _welfareRepository.getWelfareItems(
        forceRefresh: forceRefresh,
      );
      _rebuildSuccessState();
    } on Object {
      _state = const CompanyUiState(
        status: CompanyStatus.error,
        errorMessage: '복지 데이터를 불러오지 못했습니다.',
      );
    } finally {
      _isLoading = false;
      _notifyListeners();
    }
  }

  Future<void> retry() => loadCompany(forceRefresh: true);

  Future<PurchaseWelfareResult> purchaseWelfare(String welfareItemId) async {
    final result = await _purchaseWelfareUseCase.execute(welfareItemId);
    _setNotice(_purchaseMessage(result));
    return result;
  }

  Future<ActivateWelfareResult> activateWelfare(String welfareItemId) async {
    final result = await _activateWelfareUseCase.execute(welfareItemId);
    _setNotice(_activateMessage(result));
    return result;
  }

  Future<DeactivateWelfareResult> deactivateWelfare(
    String welfareItemId,
  ) async {
    final result = await _deactivateWelfareUseCase.execute(welfareItemId);
    _setNotice(_deactivateMessage(result));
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

  void _onSessionChanged(GameSessionState session) {
    _session = session;
    if (_state.status == CompanyStatus.success) {
      _rebuildSuccessState();
      _notifyListeners();
    }
  }

  void _rebuildSuccessState() {
    _state = CompanyUiState(
      status: CompanyStatus.success,
      welfareItems: List.unmodifiable(_welfareItems.map(_mapWelfareItem)),
      totalWelfareScoreLabel: _formatNumber(_session.welfareScore),
      totalUpkeepCostLabel: _formatNumber(_activeUpkeepCostPerSecond()),
      noticeMessage: _state.noticeMessage,
    );
  }

  WelfareItemUiModel _mapWelfareItem(WelfareItem item) {
    final isOwned = _session.ownedWelfareItemIds.contains(item.id);
    final isActive = _session.activeWelfareItemIds.contains(item.id);
    final priority =
        _session.welfareShutdownPriorities[item.id] ??
        WelfareShutdownPriority.normal;
    return WelfareItemUiModel(
      id: item.id,
      name: item.name,
      description: item.description,
      purchaseCostLabel: _formatNumber(item.purchaseCost),
      welfareScoreLabel: _formatNumber(item.welfareScore),
      upkeepCostLabel: _formatNumber(item.upkeepCostPerSecond),
      effectLabels: List.unmodifiable(item.effects.map(_effectLabel)),
      isOwned: isOwned,
      isActive: isActive,
      canPurchase: !isOwned && _session.money >= item.purchaseCost,
      shutdownPriority: priority,
      shutdownPriorityLabel: _priorityLabel(priority),
    );
  }

  int _activeUpkeepCostPerSecond() {
    var total = 0;
    for (final item in _welfareItems) {
      if (_session.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  String _purchaseMessage(PurchaseWelfareResult result) {
    return switch (result.status) {
      PurchaseWelfareStatus.purchased => '${result.item?.name ?? '복지'} 구매 완료',
      PurchaseWelfareStatus.notFound => '복지를 찾지 못했습니다.',
      PurchaseWelfareStatus.alreadyOwned => '이미 구매한 복지입니다.',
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

  String _priorityLabel(WelfareShutdownPriority priority) {
    return switch (priority) {
      WelfareShutdownPriority.early => '먼저 끔',
      WelfareShutdownPriority.normal => '기본',
      WelfareShutdownPriority.protected => '보호',
    };
  }

  String _effectLabel(WelfareEffect effect) {
    return switch (effect.type) {
      WelfareEffectType.developerCodePercent => '개발자 코드 +${effect.value}%',
      WelfareEffectType.payrollDebtSpeedPercent => '체불 누적 -${effect.value}%',
      WelfareEffectType.candidateHighGradeChancePercent =>
        '고급 후보 확률 +${effect.value}%',
      WelfareEffectType.clickCodePercent => '클릭 코드 +${effect.value}%',
      WelfareEffectType.resignationCountdownPercent =>
        '퇴사 카운트다운 +${effect.value}%',
    };
  }

  void _setNotice(String message) {
    _state = CompanyUiState(
      status: _state.status,
      welfareItems: _state.welfareItems,
      totalWelfareScoreLabel: _state.totalWelfareScoreLabel,
      totalUpkeepCostLabel: _state.totalUpkeepCostLabel,
      errorMessage: _state.errorMessage,
      noticeMessage: message,
    );
    _notifyListeners();
  }

  String _formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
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
}
