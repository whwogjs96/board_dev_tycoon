import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../viewmodels/company/my_project_viewmodel.dart';
import '../../../viewmodels/company/my_project_viewmodel_impl.dart';
import '../../../widgets/my_internal_project_card.dart';

class MyProjectScreen extends StatelessWidget {
  const MyProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MyProjectViewModel>(
      create: (_) => MyProjectViewModelImpl()..loadInternalProjects(),
      child: Consumer<MyProjectViewModel>(
        builder: (context, viewModel, child) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              itemCount: viewModel.internalProjects.length,
              itemBuilder: (context, index) {
                final project = viewModel.internalProjects[index];
                return MyInternalProjectCard(
                  projectName: project.name,
                  description: project.description,
                  currentIncome: project.currentIncome,
                  requiredCode: project.requiredCode,
                  codeImprovementLevel: project.codeImprovementLevel,
                  featureUpgradeLevel: project.featureUpgradeLevel,
                  onCodeImprovement: () => viewModel.upgradeCodeImprovement(project.id),
                  onFeatureUpgrade: () => viewModel.upgradeFeatureAddition(project.id),
                );
              },
            ),
          );
        },
      ),
    );
  }
} 