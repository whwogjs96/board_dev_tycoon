import 'package:flutter/material.dart';

class ResourceUiState {
  final String key;
  final IconData icon;
  final int value;
  final int profitChange;

  ResourceUiState({
    required this.key,
    required this.icon,
    required this.value,
    required this.profitChange,
  });
} 