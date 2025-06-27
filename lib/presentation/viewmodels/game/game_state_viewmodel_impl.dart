import 'package:flutter/material.dart';
import '../../../core/utils/number_display_utils.dart';
import 'game_state_viewmodel.dart';

class GameStateViewModelImpl extends GameStateViewModel {
  int _money = 0;
  int _code = 0;
  int _moneyChange = 0;
  int _codeChange = 0;

  // Formatted getters
  @override
  String get formattedMoney => NumberDisplayUtils.formatNumber(_money);

  @override
  String get formattedCode => NumberDisplayUtils.formatNumber(_code);

  @override
  String get formattedMoneyChange => NumberDisplayUtils.formatChange(_moneyChange);

  @override
  String get formattedCodeChange => NumberDisplayUtils.formatChange(_codeChange);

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
} 