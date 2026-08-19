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
import 'main_shell_ui_state.dart';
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
  String? _shownOfflineSettlementId;
  bool _isOfflineSettlementSheetOpen = false;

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
        final riskTargetTabIndex = widget.viewModel.riskTargetTabIndex;
        _scheduleOfflineSettlementSheet(widget.viewModel.offlineSettlement);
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
                  riskLevel: widget.viewModel.riskLevel,
                  riskLabel: widget.viewModel.riskLabel,
                  riskDetailLabel: widget.viewModel.riskDetailLabel,
                  onRiskPressed: riskTargetTabIndex == null
                      ? null
                      : _showRiskDetailsDialog,
                  logs: widget.viewModel.logs,
                  hasUnreadLogs: widget.viewModel.hasUnreadLogs,
                  onNotificationsOpened: widget.viewModel.markLogsAsRead,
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

  Future<void> _showRiskDetailsDialog() async {
    final targetTabIndex = widget.viewModel.riskTargetTabIndex;
    if (targetTabIndex == null) {
      return;
    }

    final riskType = widget.viewModel.riskType;
    final color = _riskDialogColor(widget.viewModel.riskLevel);
    final shouldMove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(_riskDialogIcon(widget.viewModel.riskLevel), color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(widget.viewModel.riskLabel)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.viewModel.riskDetailLabel,
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(_riskDialogMessage(riskType)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('닫기'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(_riskActionLabel(riskType)),
          ),
        ],
      ),
    );

    if (shouldMove == true && mounted) {
      widget.viewModel.selectTab(targetTabIndex);
    }
  }

  String _riskDialogMessage(HeaderRiskType type) {
    return switch (type) {
      HeaderRiskType.resignation =>
        '체불이 오래 이어져 직원 퇴사 카운트다운이 진행 중입니다. 밀린 월급을 지급하거나 인건비 구조를 확인하세요.',
      HeaderRiskType.payrollDebt =>
        '일부 직원에게 월급이 밀리고 있습니다. 체불이 커지면 퇴사 위험으로 이어질 수 있습니다.',
      HeaderRiskType.deficit => '초당 순수익이 음수입니다. 운영 수익보다 인건비나 복지 유지비 지출이 더 큽니다.',
      HeaderRiskType.maintenanceShortage =>
        '운영 프로젝트 유지에 필요한 코드가 부족합니다. 유지 코드가 부족하면 운영 수익이 비율대로 줄어듭니다.',
      HeaderRiskType.stable => '현재 즉시 대응해야 할 위험이 없습니다.',
    };
  }

  String _riskActionLabel(HeaderRiskType type) {
    return switch (type) {
      HeaderRiskType.resignation || HeaderRiskType.payrollDebt => '개발자 보기',
      HeaderRiskType.deficit => '회사 보기',
      HeaderRiskType.maintenanceShortage => '작업실 보기',
      HeaderRiskType.stable => '확인',
    };
  }

  IconData _riskDialogIcon(HeaderRiskLevel level) {
    return switch (level) {
      HeaderRiskLevel.danger => Icons.error_outline_rounded,
      HeaderRiskLevel.warning => Icons.warning_amber_rounded,
      HeaderRiskLevel.stable => Icons.check_circle_outline_rounded,
    };
  }

  Color _riskDialogColor(HeaderRiskLevel level) {
    return switch (level) {
      HeaderRiskLevel.danger => AppColors.danger,
      HeaderRiskLevel.warning => AppColors.warning,
      HeaderRiskLevel.stable => AppColors.code,
    };
  }

  void _scheduleOfflineSettlementSheet(OfflineSettlementUiModel? settlement) {
    if (settlement == null ||
        _isOfflineSettlementSheetOpen ||
        _shownOfflineSettlementId == settlement.id) {
      return;
    }
    _shownOfflineSettlementId = settlement.id;
    _isOfflineSettlementSheetOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => _OfflineSettlementSheet(settlement: settlement),
      );
      if (!mounted) {
        return;
      }
      _isOfflineSettlementSheetOpen = false;
      widget.viewModel.dismissOfflineSettlement();
    });
  }
}

class _OfflineSettlementSheet extends StatelessWidget {
  const _OfflineSettlementSheet({required this.settlement});

  final OfflineSettlementUiModel settlement;

  @override
  Widget build(BuildContext context) {
    final color = settlement.hasWarning ? AppColors.warning : AppColors.code;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: settlement.hasWarning
                      ? const Color(0xFFFFF0DF)
                      : const Color(0xFFE6F6EF),
                  child: Icon(
                    settlement.hasWarning
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '오프라인 정산',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        settlement.durationLabel,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SettlementTotalCard(settlement: settlement),
            const SizedBox(height: 14),
            _SettlementSection(
              title: '수익과 비용',
              rows: [
                _SettlementRowData('운영 수익', settlement.operatingIncomeLabel),
                _SettlementRowData('인건비', settlement.payrollPaidLabel),
                _SettlementRowData('복지 유지비', settlement.welfarePaidLabel),
              ],
            ),
            const SizedBox(height: 12),
            _SettlementSection(
              title: '코드',
              rows: [
                _SettlementRowData('생산 코드', settlement.producedCodeLabel),
                _SettlementRowData('프로젝트 투입', settlement.appliedCodeLabel),
                _SettlementRowData('운영 유지 투입', settlement.maintainedCodeLabel),
              ],
            ),
            const SizedBox(height: 12),
            _SettlementSection(
              title: '변동 사항',
              rows: [
                _SettlementRowData('체불 발생', settlement.payrollUnpaidLabel),
                _SettlementRowData(
                  '복지 자동 비활성화',
                  settlement.disabledWelfareCountLabel,
                ),
                _SettlementRowData(
                  '퇴사 직원',
                  settlement.resignedDeveloperCountLabel,
                ),
                _SettlementRowData(
                  '프로젝트 완료',
                  settlement.completedProject ? '있음' : '없음',
                ),
              ],
            ),
            if (settlement.wasCapped) ...[
              const SizedBox(height: 12),
              const Text(
                '오프라인 정산은 최대 12시간까지만 반영됩니다.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('확인'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettlementTotalCard extends StatelessWidget {
  const _SettlementTotalCard({required this.settlement});

  final OfflineSettlementUiModel settlement;

  @override
  Widget build(BuildContext context) {
    final isPositive = !settlement.moneyDeltaLabel.startsWith('-');
    final color = isPositive ? AppColors.money : AppColors.danger;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              '보유 자금 순변화',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            settlement.moneyDeltaLabel,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettlementSection extends StatelessWidget {
  const _SettlementSection({required this.title, required this.rows});

  final String title;
  final List<_SettlementRowData> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          for (final row in rows) _SettlementRow(row: row),
        ],
      ),
    );
  }
}

class _SettlementRow extends StatelessWidget {
  const _SettlementRow({required this.row});

  final _SettlementRowData row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Text(
            row.value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettlementRowData {
  const _SettlementRowData(this.label, this.value);

  final String label;
  final String value;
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
