import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../viewmodels/project/project_viewmodel.dart';
import '../../viewmodels/project/project_viewmodel_impl.dart';
import '../../widgets/project_item_widget.dart';
import '../../widgets/resource_display_section.dart';

class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ProjectViewModel>(
      create: (context) {
        final employeeRepository = Provider.of<EmployeeRepository>(
          context,
          listen: false,
        );
        final viewModel = ProjectViewModelImpl(employeeRepository);
        viewModel.loadProjects();
        return viewModel;
      },
      child: Consumer<ProjectViewModel>(
        builder: (context, projectViewModel, child) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: const Text(
                '진행가능한 프로젝트',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: AppColors.background,
              elevation: 0,
              iconTheme: const IconThemeData(color: AppColors.textPrimary),
            ),
            body: Column(
              children: [
                const ResourceDisplaySection(),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    itemCount: projectViewModel.projects.length,
                    itemBuilder: (context, index) {
                      final project = projectViewModel.projects[index];
                      return ProjectItemWidget(
                        project: project,
                        onTap: () {
                          if (project.isAvailable) {
                            // TODO: 프로젝트 시작 로직 구현
                          } else {
                            final messenger = ScaffoldMessenger.of(context);
                            messenger.hideCurrentSnackBar();
                            messenger.showSnackBar(
                              const SnackBar(content: Text('조건에 맞는 직원이 없습니다.')),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
