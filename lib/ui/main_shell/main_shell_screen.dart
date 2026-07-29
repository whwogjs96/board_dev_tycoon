import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/models/game_log_entry.dart';
import '../../domain/services/welfare_expense_service.dart';
import '../company/company_screen.dart';
import '../company/company_view_model.dart';
import '../core/themes/app_theme.dart';
import '../core/widgets/company_header.dart';
import '../developers/developers_screen.dart';
import '../developers/developers_view_model.dart';
import '../projects/projects_screen.dart';
import '../projects/projects_view_model.dart';
import '../settings/settings_screen.dart';
import '../settings/settings_view_model.dart';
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
    required this.settingsViewModel,
    required this.welfareExpenseNotifications,
  });

  final MainShellViewModel viewModel;
  final DevelopersViewModel developersViewModel;
  final ProjectsViewModel projectsViewModel;
  final WorkspaceViewModel workspaceViewModel;
  final CompanyViewModel companyViewModel;
  final SettingsViewModel settingsViewModel;
  final Stream<WelfareExpenseNotification> welfareExpenseNotifications;

  static const _destinations = <_AppDestination>[
    _AppDestination('작업실', Icons.code_rounded),
    _AppDestination('프로젝트', Icons.folder_copy_outlined),
    _AppDestination('개발자', Icons.groups_2_outlined),
    _AppDestination('회사', Icons.apartment_rounded),
    _AppDestination('설정', Icons.settings_outlined),
  ];

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final Set<int> _visitedTabIndexes = {0};
  StreamSubscription<WelfareExpenseNotification>?
  _welfareNotificationSubscription;

  @override
  void initState() {
    super.initState();
    _subscribeWelfareNotifications();
  }

  @override
  void didUpdateWidget(covariant MainShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.welfareExpenseNotifications !=
        widget.welfareExpenseNotifications) {
      unawaited(_welfareNotificationSubscription?.cancel());
      _subscribeWelfareNotifications();
    }
  }

  void _subscribeWelfareNotifications() {
    _welfareNotificationSubscription = widget.welfareExpenseNotifications
        .listen(_showWelfareExpenseNotification);
  }

  void _showWelfareExpenseNotification(
    WelfareExpenseNotification notification,
  ) {
    if (!mounted || !notification.didDisableWelfare) {
      return;
    }

    final disabledItems = notification.disabledWelfareItems;
    final firstItemName = disabledItems.first.name;
    final message = disabledItems.length == 1
        ? '$firstItemName 복지가 유지비 부족으로 자동 비활성화되었습니다.'
        : '$firstItemName 외 ${disabledItems.length - 1}개 복지가 유지비 부족으로 자동 비활성화되었습니다.';
    widget.viewModel.addLog(
      category: GameLogCategory.welfare,
      title: '복지 자동 비활성화',
      message: message,
    );
    if (!widget.viewModel.welfareAutoDisableNotificationsEnabled) {
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: '회사 보기',
            onPressed: () => widget.viewModel.selectTab(3),
          ),
        ),
      );
  }

  @override
  void dispose() {
    unawaited(_welfareNotificationSubscription?.cancel());
    super.dispose();
  }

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
                  logs: widget.viewModel.logs,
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
      4 => SettingsScreen(viewModel: widget.settingsViewModel),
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
