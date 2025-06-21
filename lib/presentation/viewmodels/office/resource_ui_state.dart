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

  ResourceUiState copyWith({
    String? key,
    IconData? icon,
    int? value,
    int? profitChange,
  }) {
    return ResourceUiState(
      key: key ?? this.key,
      icon: icon ?? this.icon,
      value: value ?? this.value,
      profitChange: profitChange ?? this.profitChange,
    );
  }
} 