import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class ResourceDisplayWidget extends StatelessWidget {
  final IconData iconData;
  final String label;
  final String valueText;
  final Color? valueColor;

  const ResourceDisplayWidget({
    super.key,
    required this.iconData,
    required this.label,
    required this.valueText,
    this.valueColor,
  });

  Color _getValueColor() {
    // valueColor가 명시적으로 지정된 경우 해당 색상 사용
    if (valueColor != null) {
      return valueColor!;
    }
    
    // valueText가 +로 시작하면 수익 색상, -로 시작하면 손실 색상 적용
    if (valueText.startsWith('+')) {
      return AppColors.profit;
    } else if (valueText.startsWith('-')) {
      return AppColors.loss;
    }
    
    // 기본 텍스트 색상
    return AppColors.textPrimary;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Icon(iconData, size: 12.0),
          const SizedBox(width: 8.0),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            valueText,
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.bold,
              color: _getValueColor(),
            ),
          ),
        ],
      ),
    );
  }
} 