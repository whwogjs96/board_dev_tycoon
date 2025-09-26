import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/utils/number_display_utils.dart';
import 'game_state_viewmodel.dart';

class GameStateViewModelImpl extends GameStateViewModel {
  int _money = 0;
  int _code = 0;
  int _moneyChange = 0;
  int _codeChange = 0;
  Timer? _ticker;

  GameStateViewModelImpl() {
    _startTicker();
  }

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
  }

  @override
  void updateCodeChange(int newChange) {
    _codeChange = newChange;
    notifyListeners();
  }

  // Add/Subtract methods
  @override
  void addMoney(int amount) {
    _money += amount;
    notifyListeners();
  }

  @override
  void subtractMoney(int amount) {
    _money -= amount;
    notifyListeners();
  }

  @override
  void addCode(int amount) {
    _code += amount;
    notifyListeners();
  }

  @override
  void subtractCode(int amount) {
    _code -= amount;
    notifyListeners();
  }

  @override
  void addMoneyChange(int amount) {
    _moneyChange += amount;
    notifyListeners();
  }

  @override
  void subtractMoneyChange(int amount) {
    _moneyChange -= amount;
    notifyListeners();
  }

  @override
  void addCodeChange(int amount) {
    _codeChange += amount;
    notifyListeners();
  }

  @override
  void subtractCodeChange(int amount) {
    _codeChange -= amount;
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_moneyChange == 0 && _codeChange == 0) {
        return;
      }
      _money += _moneyChange;
      if (_money <= 0) {
        _money = 0;
      }
      _code += _codeChange;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
