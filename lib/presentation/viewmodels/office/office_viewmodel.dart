import 'package:flutter/material.dart';
import 'resource_ui_state.dart';

abstract class OfficeViewModel with ChangeNotifier {
  ResourceUiState get dollarUiState;
  ResourceUiState get codeUiState;

  void incrementCode();
  void testUpdate(); // 데이터 변경 테스트를 위한 임시 메서드
} 