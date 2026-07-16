import 'package:flutter/material.dart';

import '../company/company_screen.dart';
import '../company/company_view_model.dart';
import '../core/themes/app_theme.dart';
import '../core/widgets/company_header.dart';
import '../developers/developers_screen.dart';
import '../developers/developers_view_model.dart';
import '../projects/projects_screen.dart';
import '../projects/projects_view_model.dart';
import '../workspace/workspace_screen.dart';
import '../workspace/workspace_view_model.dart';
import 'main_shell_view_model.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.viewModel,
    required this.developersViewModel,
    required this.projectsViewModel,
    required this.workspaceViewModel,
    required this.companyViewModel,
  });

  final MainShellViewModel viewModel;
  final DevelopersViewModel developersViewModel;
  final ProjectsViewModel projectsViewModel;
  final WorkspaceViewModel workspaceViewModel;
  final CompanyViewModel companyViewModel;

  static const _destinations = <_AppDestination>[
    _AppDestination('작업실', Icons.code_rounded),
    _AppDestination('프로젝트', Icons.folder_copy_outlined),
    _AppDestination('개발자', Icons.groups_2_outlined),
    _AppDestination('회사', Icons.apartment_rounded),
  ];

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final Set<int> _visitedTabIndexes = {0};

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final selectedIndex = widget.viewModel.selectedIndex;
        _visitedTabIndexes.add(selectedIndex);

        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail = constraints.maxWidth >= 900;
            final content = Column(
              children: [
                CompanyHeader(
                  moneyLabel: widget.viewModel.moneyLabel,
                  netIncomeLabel: widget.viewModel.netIncomeLabel,
                  welfareScoreLabel: widget.viewModel.welfareScoreLabel,
                  payrollExpenseLabel: widget.viewModel.payrollExpenseLabel,
                ),
                Expanded(
                  child: IndexedStack(
                    index: selectedIndex,
                    children: [
                      for (
                        var index = 0;
                        index < MainShellScreen._destinations.length;
                        index += 1
                      )
                        _buildTab(index),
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
                            selectedIndex: selectedIndex,
                            onDestinationSelected: widget.viewModel.selectTab,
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
                      selectedIndex: selectedIndex,
                      onDestinationSelected: widget.viewModel.selectTab,
                      destinations: [
                        for (final destination in MainShellScreen._destinations)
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

  Widget _buildTab(int index) {
    if (!_visitedTabIndexes.contains(index)) {
      return const SizedBox.shrink();
    }

    return switch (index) {
      0 => WorkspaceScreen(
        viewModel: widget.workspaceViewModel,
        onChooseProject: () => widget.viewModel.selectTab(1),
      ),
      1 => ProjectsScreen(
        viewModel: widget.projectsViewModel,
        onProjectStarted: () => widget.viewModel.selectTab(0),
      ),
      2 => DevelopersScreen(viewModel: widget.developersViewModel),
      3 => CompanyScreen(viewModel: widget.companyViewModel),
      _ => const SizedBox.shrink(),
    };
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
