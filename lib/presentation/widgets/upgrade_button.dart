import 'package:flutter/material.dart';

class UpgradeButton extends StatelessWidget {
  final String title;
  final int currentLevel;
  final int nextLevel;
  final String effect;
  final int cost;
  final VoidCallback? onPressed;

  const UpgradeButton({
    super.key,
    required this.title,
    required this.currentLevel,
    required this.nextLevel,
    required this.effect,
    required this.cost,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.all(12),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Lv.$currentLevel → Lv.$nextLevel',
            style: const TextStyle(
              fontSize: 10,
            ),
          ),
          Text(
            effect,
            style: const TextStyle(
              fontSize: 8,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            '비용: $cost',
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
} 