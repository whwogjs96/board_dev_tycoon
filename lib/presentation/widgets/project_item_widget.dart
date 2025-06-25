import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/number_display_utils.dart';
import '../viewmodels/project/project_list_ui_state.dart';

class ProjectItemWidget extends StatelessWidget {
  final ProjectListUiState project;

  const ProjectItemWidget({
    super.key,
    required this.project,
  });

  String _getProjectTypeText() {
    if (project.type is OutsourcingProject) {
      return '외주 프로젝트';
    } else if (project.type is InHouseProject) {
      return '내부 프로젝트';
    }
    return '';
  }

  Color _getProjectTypeColor() {
    if (project.type is OutsourcingProject) {
      return Colors.green;
    } else if (project.type is InHouseProject) {
      return Colors.orange;
    }
    return Colors.grey;
  }

  int _getReward() {
    if (project.type is OutsourcingProject) {
      return (project.type as OutsourcingProject).lumpSumReward;
    } else if (project.type is InHouseProject) {
      return (project.type as InHouseProject).continuousReward;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 프로젝트 아이콘
            Icon(
              project.projectIcon,
              size: 40,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            // 프로젝트 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 프로젝트 이름과 타입
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          project.projectName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        _getProjectTypeText(),
                        style: TextStyle(
                          fontSize: 14,
                          color: _getProjectTypeColor(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // 프로젝트 설명
                  Text(
                    project.projectDescription,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // 필요한 코드 양과 보상
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '필요 코드: ${NumberDisplayUtils.formatNumber(project.amountOfCodeNeeded)}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.loss,
                        ),
                      ),
                      Text(
                        '보상: ${NumberDisplayUtils.formatNumber(_getReward())}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.profit,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
} 