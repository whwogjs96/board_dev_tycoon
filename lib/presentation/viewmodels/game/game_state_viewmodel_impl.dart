import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/utils/number_display_utils.dart';
import '../../../domain/entities/offline_earnings.dart';
import '../../../domain/usecases/apply_offline_earnings_usecase.dart';
import '../../../domain/usecases/save_settlement_usecase.dart';
import 'game_state_viewmodel.dart';

class GameStateViewModelImpl extends GameStateViewModel
    with WidgetsBindingObserver {
  GameStateViewModelImpl({
    required ApplyOfflineEarningsUseCase applyOfflineEarningsUseCase,
    required SaveSettlementUseCase saveSettlementUseCase,
  }) : _applyOfflineEarningsUseCase = applyOfflineEarningsUseCase,
       _saveSettlementUseCase = saveSettlementUseCase {
    WidgetsBinding.instance.addObserver(this);
    _startTicker();
  }

  final ApplyOfflineEarningsUseCase _applyOfflineEarningsUseCase;
  final SaveSettlementUseCase _saveSettlementUseCase;

  int _money = 0;
  int _code = 0;
  int _moneyChange = 0;
  int _codeChange = 0;
  Timer? _ticker;
  bool _isPersistScheduled = false;

  // Formatted getters
  @override
  String get formattedMoney => NumberDisplayUtils.formatNumber(_money);

  @override
  String get formattedCode => NumberDisplayUtils.formatNumber(_code);

  @override
  String get formattedMoneyChange =>
      NumberDisplayUtils.formatChange(_moneyChange);

  @override
  String get formattedCodeChange =>
      NumberDisplayUtils.formatChange(_codeChange);

  @override
  int get money => _money;

  @override
  int get code => _code;

  @override
  int get moneyChange => _moneyChange;

  @override
  int get codeChange => _codeChange;

  @override
  Future<void> initialize() async {
    final OfflineEarnings earnings = await _applyOfflineEarningsUseCase
        .execute();
    _money = earnings.baseMoney;
    _code = earnings.baseCode;

    if (earnings.hasReward) {
      _applyOfflineReward(earnings);
    } else {
      notifyListeners();
    }

    if (earnings.appliedDuration >= const Duration(minutes: 1)) {
      // TODO: 오프라인 수익 정산 결과를 사용자에게 보여주는 다이얼로그를 띄웁니다.
    }
    await _persistSettlement();
  }

  // Update methods
  @override
  void updateMoney(int newMoney) {
    _money = newMoney;
    notifyListeners();
  }

  @override
  void updateCode(int newCode) {
    _code = newCode;
    notifyListeners();
  }

  @override
  void updateMoneyChange(int newChange) {
    _moneyChange = newChange;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void updateCodeChange(int newChange) {
    _codeChange = newChange;
    notifyListeners();
    _queuePersistSettlement();
  }

  // Add/Subtract methods
  @override
  void addMoney(int amount) {
    final updated = _money + amount;
    _money = updated < 0 ? 0 : updated;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void subtractMoney(int amount) {
    addMoney(-amount);
  }

  @override
  void addCode(int amount) {
    final updated = _code + amount;
    _code = updated < 0 ? 0 : updated;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void subtractCode(int amount) {
    addCode(-amount);
  }

  @override
  void addMoneyChange(int amount) {
    _moneyChange += amount;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void subtractMoneyChange(int amount) {
    _moneyChange -= amount;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void addCodeChange(int amount) {
    _codeChange += amount;
    notifyListeners();
    _queuePersistSettlement();
  }

  @override
  void subtractCodeChange(int amount) {
    _codeChange -= amount;
    notifyListeners();
    _queuePersistSettlement();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_moneyChange == 0 && _codeChange == 0) {
        return;
      }
      final updatedMoney = _money + _moneyChange;
      _money = updatedMoney < 0 ? 0 : updatedMoney;

      final updatedCode = _code + _codeChange;
      _code = updatedCode < 0 ? 0 : updatedCode;
      notifyListeners();
      _queuePersistSettlement();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _queuePersistSettlement();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _queuePersistSettlement();
    }
  }

  void _applyOfflineReward(OfflineEarnings earnings) {
    if (!earnings.hasReward) {
      return;
    }
    if (earnings.moneyDelta != 0) {
      final updatedMoney = _money + earnings.moneyDelta;
      _money = updatedMoney < 0 ? 0 : updatedMoney;
    }
    if (earnings.codeDelta != 0) {
      final updatedCode = _code + earnings.codeDelta;
      _code = updatedCode < 0 ? 0 : updatedCode;
    }
    notifyListeners();
  }

  Future<void> _persistSettlement() {
    return _saveSettlementUseCase.execute(
      moneyChange: _moneyChange,
      codeChange: _codeChange,
      currentMoney: _money,
      currentCode: _code,
    );
  }

  void _queuePersistSettlement() {
    if (_isPersistScheduled) {
      return;
    }
    _isPersistScheduled = true;
    scheduleMicrotask(() async {
      _isPersistScheduled = false;
      await _persistSettlement();
    });
  }
}
