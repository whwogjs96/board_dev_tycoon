import 'package:flutter/material.dart';

class TabUiState {
  final String title;
  final IconData icon;
  final Widget screen;

  const TabUiState({
    required this.title,
    required this.icon,
    required this.screen,
  });
} 