import 'package:flutter/material.dart';

import '../company/company_screen.dart';
import '../core/themes/app_theme.dart';
import '../core/widgets/company_header.dart';
import '../developers/developers_screen.dart';
import '../developers/developers_view_model.dart';
import '../projects/projects_screen.dart';
import '../projects/projects_view_model.dart';
import '../workspace/workspace_screen.dart';
import '../workspace/workspace_view_model.dart';
import 'main_shell_view_model.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({
    super.key,
    required this.viewModel,
    required this.developersViewModel,
    required this.projectsViewModel,
    required this.workspaceViewModel,
  });

  final MainShellViewModel viewModel;
  final DevelopersViewModel developersViewModel;
  final ProjectsViewModel projectsViewModel;
  final WorkspaceViewModel workspaceViewModel;

  static const _destinations = <_AppDestination>[
    _AppDestination('작업실', Icons.code_rounded),
    _AppDestination('프로젝트', Icons.folder_copy_outlined),
    _AppDestination('개발자', Icons.groups_2_outlined),
    _AppDestination('회사', Icons.apartment_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail = constraints.maxWidth >= 900;
            final content = Column(
              children: [
                CompanyHeader(moneyLabel: viewModel.moneyLabel),
                Expanded(
                  child: IndexedStack(
                    index: viewModel.selectedIndex,
                    children: [
                      WorkspaceScreen(
                        viewModel: workspaceViewModel,
                        onChooseProject: () => viewModel.selectTab(1),
                      ),
                      ProjectsScreen(
                        viewModel: projectsViewModel,
                        onProjectStarted: () => viewModel.selectTab(0),
                      ),
                      DevelopersScreen(viewModel: developersViewModel),
                      const CompanyScreen(),
                    ],
                  ),
                ),
              ],
            );

            return Scaffold(
              body: SafeArea(
                child: useRail
                    ? Row(
                        children: [
                          _AppNavigationRail(
                            selectedIndex: viewModel.selectedIndex,
                            onDestinationSelected: viewModel.selectTab,
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(child: content),
                        ],
                      )
                    : content,
              ),
              bottomNavigationBar: useRail
                  ? null
                  : NavigationBar(
                      selectedIndex: viewModel.selectedIndex,
                      onDestinationSelected: viewModel.selectTab,
                      destinations: [
                        for (final destination in _destinations)
                          NavigationDestination(
                            icon: Icon(destination.icon),
                            selectedIcon: Icon(destination.icon),
                            label: destination.label,
                          ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class _AppNavigationRail extends StatelessWidget {
  const _AppNavigationRail({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      backgroundColor: AppColors.surface,
      indicatorColor: const Color(0xFFDDF4ED),
      labelType: NavigationRailLabelType.all,
      leading: const Padding(
        padding: EdgeInsets.only(top: 8, bottom: 18),
        child: Icon(Icons.terminal_rounded, color: AppColors.code, size: 30),
      ),
      destinations: [
        for (final destination in MainShellScreen._destinations)
          NavigationRailDestination(
            icon: Icon(destination.icon),
            selectedIcon: Icon(destination.icon, color: AppColors.code),
            label: Text(destination.label),
          ),
      ],
    );
  }
}

class _AppDestination {
  const _AppDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}
