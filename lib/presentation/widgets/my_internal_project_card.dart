import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/number_display_utils.dart';

class MyInternalProjectCard extends StatelessWidget {
  final String projectName;
  final String description;
  final int currentIncome;
  final int requiredCode;
  final int codeImprovementLevel;
  final int featureUpgradeLevel;
  final VoidCallback? onCodeImprovement;
  final VoidCallback? onFeatureUpgrade;

  const MyInternalProjectCard({
    super.key,
    required this.projectName,
    required this.description,
    required this.currentIncome,
    required this.requiredCode,
    required this.codeImprovementLevel,
    required this.featureUpgradeLevel,
    this.onCodeImprovement,
    this.onFeatureUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 프로젝트 헤더
            Row(
              children: [
                const Icon(
                  Icons.business,
                  size: 24,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    projectName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // 프로젝트 설명
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            
            // 현재 상태 정보
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '현재 수익: +${NumberDisplayUtils.formatNumber(currentIncome)}/초',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.profit,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '필요 코드: ${NumberDisplayUtils.formatNumber(requiredCode)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.loss,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // 업그레이드 버튼들
            Row(
              children: [
                Expanded(
                  child: _buildUpgradeButton(
                    title: '코드 개선',
                    level: codeImprovementLevel,
                    color: Colors.blue,
                    onPressed: onCodeImprovement,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildUpgradeButton(
                    title: '기능 추가',
                    level: featureUpgradeLevel,
                    color: Colors.green,
                    onPressed: onFeatureUpgrade,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpgradeButton({
    required String title,
    required int level,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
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
            'Lv.$level',
            style: const TextStyle(
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
} 