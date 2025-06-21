import 'package:flutter/material.dart';
import 'office_viewmodel.dart';
import 'resource_ui_state.dart';

class OfficeViewModelImpl extends OfficeViewModel {
  late ResourceUiState _dollarUiState;
  late ResourceUiState _codeUiState;

  OfficeViewModelImpl() {
    _dollarUiState = ResourceUiState(
      key: 'dollar',
      icon: Icons.monetization_on,
      value: 0,
      profitChange: 0,
    );
    _codeUiState = ResourceUiState(
      key: 'code',
      icon: Icons.keyboard,
      value: 0,
      profitChange: 0,
    );
  }

  @override
  ResourceUiState get dollarUiState => _dollarUiState;

  @override
  ResourceUiState get codeUiState => _codeUiState;

  @override
  void incrementCode() {
    _codeUiState = _codeUiState.copyWith(value: _codeUiState.value + 1);
    notifyListeners();
  }

  @override
  void testUpdate() {
    // 1초마다 데이터가 변경되는 것을 테스트
    _dollarUiState = ResourceUiState(
        key: 'dollar',
        icon: Icons.monetization_on,
        value: _dollarUiState.value + 100,
        profitChange: _dollarUiState.profitChange + 1);

    _codeUiState = ResourceUiState(
        key: 'code',
        icon: Icons.keyboard,
        value: _codeUiState.value - 50,
        profitChange: _codeUiState.profitChange - 5);
        
    // View에 변경 사항을 알림
    notifyListeners();
  }
} 