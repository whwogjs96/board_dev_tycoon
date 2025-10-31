import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/number_display_utils.dart';
import '../viewmodels/project/project_list_ui_state.dart';

class ProjectItemWidget extends StatelessWidget {
  final ProjectListUiState project;
  final VoidCallback? onTap;

  const ProjectItemWidget({super.key, required this.project, this.onTap});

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
    final bool isAvailable = project.isAvailable;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: isAvailable ? 1.0 : 0.5,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      project.projectIcon,
                      size: 40,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                          Text(
                            project.projectDescription,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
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
              if (project.requirements.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '필요 인력',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isAvailable
                        ? AppColors.textSecondary
                        : AppColors.loss,
                  ),
                ),
                const SizedBox(height: 4),
                ...project.requirements.map(
                  (requirement) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '• $requirement',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
              if (!isAvailable && project.unmetRequirements.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8.0,
                    horizontal: 12.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.loss.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '조건 미충족',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.loss,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...project.unmetRequirements.map(
                        (requirement) => Text(
                          '• $requirement',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.loss,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
