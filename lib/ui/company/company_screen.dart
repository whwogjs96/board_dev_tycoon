import 'package:flutter/material.dart';

import '../../domain/models/welfare_shutdown_priority.dart';
import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_screen.dart';
import 'company_ui_state.dart';
import 'company_view_model.dart';

class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key, required this.viewModel});

  final CompanyViewModel viewModel;

  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.loadCompany();
  }

  @override
  void didUpdateWidget(covariant CompanyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      widget.viewModel.loadCompany();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return DefaultTabController(
          length: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHeading(
                  title: '회사',
                  subtitle: '복지와 장비를 개선해 더 좋은 팀을 만드세요.',
                ),
                const SizedBox(height: 18),
                const _CompanyTabBar(),
                const SizedBox(height: 14),
                Expanded(child: _buildContent(state)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(CompanyUiState state) {
    return switch (state.status) {
      CompanyStatus.initial ||
      CompanyStatus.loading => const Center(child: CircularProgressIndicator()),
      CompanyStatus.error => _CompanyLoadError(
        message: state.errorMessage ?? '알 수 없는 오류가 발생했습니다.',
        onRetry: widget.viewModel.retry,
      ),
      CompanyStatus.success => TabBarView(
        children: [
          _WelfareList(
            state: state,
            onPurchase: _purchaseWelfare,
            onActiveChanged: _setWelfareActive,
            onPriorityChanged: widget.viewModel.setShutdownPriority,
          ),
          _EquipmentList(
            state: state,
            onPurchase: _purchaseEquipment,
            onActiveChanged: _setEquipmentActive,
            onUpgrade: _upgradeEquipment,
          ),
          const EmptySection(
            icon: Icons.bolt_rounded,
            title: '인센티브 관리는 준비 중입니다.',
            message: '일시 버프와 보상 정책은 이후 단계에서 연결합니다.',
          ),
        ],
      ),
    };
  }

  Future<void> _purchaseWelfare(WelfareItemUiModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.viewModel.purchaseWelfare(item.id);
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(widget.viewModel.state.noticeMessage ?? '복지를 구매했습니다.'),
      ),
    );
  }

  Future<void> _setWelfareActive(WelfareItemUiModel item, bool active) async {
    final messenger = ScaffoldMessenger.of(context);
    if (active) {
      await widget.viewModel.activateWelfare(item.id);
    } else {
      await widget.viewModel.deactivateWelfare(item.id);
    }
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(widget.viewModel.state.noticeMessage ?? '복지 상태를 변경했습니다.'),
      ),
    );
  }

  Future<void> _purchaseEquipment(EquipmentItemUiModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.viewModel.purchaseEquipment(item.id);
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(widget.viewModel.state.noticeMessage ?? '장비를 구매했습니다.'),
      ),
    );
  }

  Future<void> _setEquipmentActive(
    EquipmentItemUiModel item,
    bool active,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (active) {
      await widget.viewModel.activateEquipment(item.id);
    } else {
      await widget.viewModel.deactivateEquipment(item.id);
    }
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(widget.viewModel.state.noticeMessage ?? '장비 상태를 변경했습니다.'),
      ),
    );
  }

  Future<void> _upgradeEquipment(EquipmentItemUiModel item) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.viewModel.upgradeEquipment(item.id);
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(widget.viewModel.state.noticeMessage ?? '장비를 업그레이드했습니다.'),
      ),
    );
  }
}

class _CompanyTabBar extends StatelessWidget {
  const _CompanyTabBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF0F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
        ),
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800),
        tabs: const [
          Tab(text: '복지'),
          Tab(text: '장비'),
          Tab(text: '인센티브'),
        ],
      ),
    );
  }
}

class _WelfareList extends StatelessWidget {
  const _WelfareList({
    required this.state,
    required this.onPurchase,
    required this.onActiveChanged,
    required this.onPriorityChanged,
  });

  final CompanyUiState state;
  final ValueChanged<WelfareItemUiModel> onPurchase;
  final void Function(WelfareItemUiModel item, bool active) onActiveChanged;
  final void Function(String welfareItemId, WelfareShutdownPriority priority)
  onPriorityChanged;

  @override
  Widget build(BuildContext context) {
    if (state.welfareItems.isEmpty) {
      return const EmptySection(
        icon: Icons.chair_alt_outlined,
        title: '등록된 복지가 없습니다.',
        message: '복지 데이터를 불러오면 이곳에서 관리합니다.',
      );
    }

    return ListView.separated(
      key: const PageStorageKey('welfare-items'),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: state.welfareItems.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _WelfareSummary(state: state);
        }
        final item = state.welfareItems[index - 1];
        return _WelfareCard(
          item: item,
          onPurchase: () => onPurchase(item),
          onActiveChanged: (active) => onActiveChanged(item, active),
          onPriorityChanged: (priority) => onPriorityChanged(item.id, priority),
        );
      },
    );
  }
}

class _WelfareSummary extends StatelessWidget {
  const _WelfareSummary({required this.state});

  final CompanyUiState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAEC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF2DEAC)),
      ),
      child: Row(
        children: [
          _SummaryMetric(
            icon: Icons.favorite_rounded,
            label: '복지 점수',
            value: state.totalWelfareScoreLabel,
            color: AppColors.welfare,
          ),
          const SizedBox(width: 14),
          _SummaryMetric(
            icon: Icons.payments_outlined,
            label: '유지비',
            value: '${state.totalUpkeepCostLabel}/s',
            color: AppColors.warning,
          ),
        ],
      ),
    );
  }
}

class _EquipmentList extends StatelessWidget {
  const _EquipmentList({
    required this.state,
    required this.onPurchase,
    required this.onActiveChanged,
    required this.onUpgrade,
  });

  final CompanyUiState state;
  final ValueChanged<EquipmentItemUiModel> onPurchase;
  final void Function(EquipmentItemUiModel item, bool active) onActiveChanged;
  final ValueChanged<EquipmentItemUiModel> onUpgrade;

  @override
  Widget build(BuildContext context) {
    if (state.equipmentItems.isEmpty) {
      return const EmptySection(
        icon: Icons.devices_other_rounded,
        title: '등록된 장비가 없습니다.',
        message: '장비 데이터를 불러오면 이곳에서 관리합니다.',
      );
    }

    return ListView.separated(
      key: const PageStorageKey('equipment-items'),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: state.equipmentItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = state.equipmentItems[index];
        return _EquipmentCard(
          item: item,
          onPurchase: () => onPurchase(item),
          onActiveChanged: (active) => onActiveChanged(item, active),
          onUpgrade: () => onUpgrade(item),
        );
      },
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  const _EquipmentCard({
    required this.item,
    required this.onPurchase,
    required this.onActiveChanged,
    required this.onUpgrade,
  });

  final EquipmentItemUiModel item;
  final VoidCallback onPurchase;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(item.description),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Pill(
                  label: item.isOwned ? (item.isActive ? '활성' : '보유') : '미구매',
                  color: item.isActive
                      ? AppColors.code
                      : (item.isOwned ? AppColors.progress : AppColors.warning),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoPill(
                  icon: Icons.stacked_bar_chart_rounded,
                  label: item.levelLabel,
                ),
                _InfoPill(
                  icon: Icons.shopping_bag_outlined,
                  label: '구매 ${item.purchaseCostLabel}',
                ),
                _InfoPill(
                  icon: Icons.upgrade_rounded,
                  label: item.isMaxLevel
                      ? '최대 레벨'
                      : '강화 ${item.upgradeCostLabel}',
                ),
                for (final effectLabel in item.effectLabels)
                  _InfoPill(
                    icon: Icons.auto_awesome_rounded,
                    label: effectLabel,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (item.isOwned)
              _OwnedEquipmentControls(
                item: item,
                onActiveChanged: onActiveChanged,
                onUpgrade: onUpgrade,
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: item.canPurchase ? onPurchase : null,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('구매'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OwnedEquipmentControls extends StatelessWidget {
  const _OwnedEquipmentControls({
    required this.item,
    required this.onActiveChanged,
    required this.onUpgrade,
  });

  final EquipmentItemUiModel item;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: item.isActive,
            onChanged: onActiveChanged,
            title: const Text(
              '장비 활성화',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              item.isActive ? '현재 효과에 반영 중' : '비활성 상태라 효과가 적용되지 않음',
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: item.canUpgrade ? onUpgrade : null,
              icon: const Icon(Icons.upgrade_rounded),
              label: Text(item.isMaxLevel ? '최대 레벨' : '업그레이드'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelfareCard extends StatelessWidget {
  const _WelfareCard({
    required this.item,
    required this.onPurchase,
    required this.onActiveChanged,
    required this.onPriorityChanged,
  });

  final WelfareItemUiModel item;
  final VoidCallback onPurchase;
  final ValueChanged<bool> onActiveChanged;
  final ValueChanged<WelfareShutdownPriority> onPriorityChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(item.description),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Pill(
                  label: item.isOwned ? (item.isActive ? '활성' : '보유') : '미구매',
                  color: item.isActive
                      ? AppColors.code
                      : (item.isOwned ? AppColors.progress : AppColors.warning),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoPill(
                  icon: Icons.shopping_bag_outlined,
                  label: '구매 ${item.purchaseCostLabel}',
                ),
                _InfoPill(
                  icon: Icons.favorite_border_rounded,
                  label: '복지 +${item.welfareScoreLabel}',
                ),
                _InfoPill(
                  icon: Icons.payments_outlined,
                  label: '유지 ${item.upkeepCostLabel}/s',
                ),
                for (final effectLabel in item.effectLabels)
                  _InfoPill(
                    icon: Icons.auto_awesome_rounded,
                    label: effectLabel,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (item.isOwned)
              _OwnedWelfareControls(
                item: item,
                onActiveChanged: onActiveChanged,
                onPriorityChanged: onPriorityChanged,
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: item.canPurchase ? onPurchase : null,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('구매'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OwnedWelfareControls extends StatelessWidget {
  const _OwnedWelfareControls({
    required this.item,
    required this.onActiveChanged,
    required this.onPriorityChanged,
  });

  final WelfareItemUiModel item;
  final ValueChanged<bool> onActiveChanged;
  final ValueChanged<WelfareShutdownPriority> onPriorityChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: item.isActive,
            onChanged: onActiveChanged,
            title: const Text(
              '복지 활성화',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              item.isActive ? '현재 복지 점수와 유지비에 반영 중' : '비활성 상태라 유지비가 들지 않음',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '비활성화 우선순위',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                item.shutdownPriorityLabel,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<WelfareShutdownPriority>(
              key: Key('welfare-shutdown-priority-${item.id}'),
              showSelectedIcon: false,
              selected: {item.shutdownPriority},
              segments: const [
                ButtonSegment(
                  value: WelfareShutdownPriority.early,
                  icon: Icon(Icons.power_settings_new_rounded, size: 16),
                  label: Text('먼저'),
                ),
                ButtonSegment(
                  value: WelfareShutdownPriority.normal,
                  icon: Icon(Icons.drag_handle_rounded, size: 16),
                  label: Text('기본'),
                ),
                ButtonSegment(
                  value: WelfareShutdownPriority.protected,
                  icon: Icon(Icons.shield_outlined, size: 16),
                  label: Text('보호'),
                ),
              ],
              onSelectionChanged: (selection) =>
                  onPriorityChanged(selection.single),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyLoadError extends StatelessWidget {
  const _CompanyLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EmptySection(
            icon: Icons.error_outline_rounded,
            title: '회사 데이터를 불러오지 못했습니다.',
            message: message,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('다시 시도'),
          ),
        ],
      ),
    );
  }
}
