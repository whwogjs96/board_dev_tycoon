import 'package:flutter/material.dart';

abstract class GameStateViewModel extends ChangeNotifier {
  // Formatted getters
  String get formattedMoney;
  String get formattedCode;
  String get formattedMoneyChange;
  String get formattedCodeChange;

  // Raw values
  int get money;
  int get code;
  int get moneyChange;
  int get codeChange;

  Future<void> initialize();

  // Update methods
  void updateMoney(int newMoney);
  void updateCode(int newCode);
  void updateMoneyChange(int newChange);
  void updateCodeChange(int newChange);

  // Add/Subtract methods
  void addMoney(int amount);
  void subtractMoney(int amount);
  void addCode(int amount);
  void subtractCode(int amount);

  // Change modifiers
  void addMoneyChange(int amount);
  void subtractMoneyChange(int amount);
  void addCodeChange(int amount);
  void subtractCodeChange(int amount);
}
