import 'package:flutter/material.dart';

import '../../domain/models/developer_grade.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/models/payroll_priority.dart';
import '../../domain/use_cases/developer_employment_use_cases.dart';
import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_screen.dart';
import 'developers_ui_state.dart';
import 'developers_view_model.dart';

class DevelopersScreen extends StatefulWidget {
  const DevelopersScreen({super.key, required this.viewModel});

  final DevelopersViewModel viewModel;

  @override
  State<DevelopersScreen> createState() => _DevelopersScreenState();
}

class _DevelopersScreenState extends State<DevelopersScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.loadDevelopers();
  }

  @override
  void didUpdateWidget(covariant DevelopersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      widget.viewModel.loadDevelopers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return DefaultTabController(
          length: 2,
          initialIndex: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHeading(
                  title: '개발자',
                  subtitle: '팀의 생산량과 월급, 스트레스를 관리하세요.',
                ),
                const SizedBox(height: 18),
                _DeveloperTabBar(
                  hiredCount: state.hiredDevelopers.length,
                  candidateCount: state.candidates.length,
                  hireCapacityLabel: state.hireCapacityLabel,
                  isHireCapacityFull: state.isHireCapacityFull,
                ),
                const SizedBox(height: 12),
                Expanded(child: _buildContent(state)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(DevelopersUiState state) {
    return switch (state.status) {
      DevelopersStatus.initial || DevelopersStatus.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      DevelopersStatus.error => _DeveloperLoadError(
        message: state.errorMessage ?? '알 수 없는 오류가 발생했습니다.',
        onRetry: widget.viewModel.retry,
      ),
      DevelopersStatus.success => TabBarView(
        children: [
          _HiredDeveloperList(
            developers: state.hiredDevelopers,
            showPayrollRiskOnly: state.showPayrollRiskOnly,
            payrollRiskDeveloperCount: state.payrollRiskDeveloperCount,
            onShowPayrollRiskOnlyChanged:
                widget.viewModel.setShowPayrollRiskOnly,
            onFire: _fireDeveloper,
            onPayrollPriorityChanged: widget.viewModel.setPayrollPriority,
            onRepayPayrollDebt: _repayPayrollDebt,
            onDeveloperTap: _showDeveloperDetails,
          ),
          Column(
            children: [
              _DeveloperFilters(
                selectedGrade: state.selectedGrade,
                selectedPart: state.selectedPart,
                onGradeChanged: widget.viewModel.selectGrade,
                onPartChanged: widget.viewModel.selectPart,
              ),
              const SizedBox(height: 12),
              _CandidateActions(
                refreshCostLabel: state.refreshCostLabel,
                canRefresh: state.canRefreshCandidates,
                onRefresh: _refreshCandidates,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _CandidateList(
                  candidates: state.candidates,
                  isRefreshing: state.isRefreshing,
                  onCandidateTap: _showDeveloperDetails,
                ),
              ),
            ],
          ),
        ],
      ),
    };
  }

  void _showDeveloperDetails(DeveloperListItemUiModel developer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _DeveloperDetailsSheet(
        developer: developer,
        onHire: !developer.isHired && developer.canHire
            ? () => _hireDeveloper(developer.id)
            : null,
      ),
    );
  }

  Future<void> _hireDeveloper(String developerId) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await widget.viewModel.hireDeveloper(developerId);
    if (!mounted) {
      return;
    }
    navigator.pop();
    final message = switch (result.status) {
      HireDeveloperStatus.hired => '${result.developer?.name ?? '개발자'} 고용 완료',
      HireDeveloperStatus.notFound => '후보를 찾지 못했습니다.',
      HireDeveloperStatus.alreadyHired => '이미 고용한 개발자입니다.',
      HireDeveloperStatus.notEnoughMoney => '고용 비용이 부족합니다.',
      HireDeveloperStatus.insufficientWelfare => '복지 점수가 부족합니다.',
      HireDeveloperStatus.officeFull => '사무실 수용 인원이 부족합니다.',
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refreshCandidates() async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.viewModel.refreshCandidates();
    if (!mounted) {
      return;
    }
    final message = widget.viewModel.state.noticeMessage ?? '이력서를 새로 받았습니다.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _fireDeveloper(DeveloperListItemUiModel developer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _FireDeveloperDialog(developer: developer),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await widget.viewModel.fireDeveloper(developer.id);
    if (!mounted) {
      return;
    }
    final message = widget.viewModel.state.noticeMessage ?? '개발자를 해고했습니다.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _repayPayrollDebt(DeveloperListItemUiModel developer) async {
    await widget.viewModel.repayPayrollDebt(developer.id);
    if (!mounted) {
      return;
    }
    final message = widget.viewModel.state.noticeMessage ?? '밀린 월급을 지급했습니다.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _DeveloperTabBar extends StatelessWidget {
  const _DeveloperTabBar({
    required this.hiredCount,
    required this.candidateCount,
    required this.hireCapacityLabel,
    required this.isHireCapacityFull,
  });

  final int hiredCount;
  final int candidateCount;
  final String hireCapacityLabel;
  final bool isHireCapacityFull;

  @override
  Widget build(BuildContext context) {
    final capacityColor = isHireCapacityFull
        ? AppColors.warning
        : AppColors.code;
    return Column(
      children: [
        Container(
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
            tabs: [
              Tab(text: '재직자 $hiredCount'),
              Tab(text: '채용 후보 $candidateCount'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.meeting_room_outlined, size: 16, color: capacityColor),
            const SizedBox(width: 6),
            Text(
              '사무실 수용 인원 $hireCapacityLabel',
              style: TextStyle(
                color: capacityColor,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            const Text(
              '사무실 확장 장비 활성화 시 증가',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }
}

class _CandidateActions extends StatelessWidget {
  const _CandidateActions({
    required this.refreshCostLabel,
    required this.canRefresh,
    required this.onRefresh,
  });

  final String refreshCostLabel;
  final bool canRefresh;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '후보 이력서는 비용을 내고 다시 받을 수 있습니다.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.tonalIcon(
          onPressed: canRefresh ? onRefresh : null,
          icon: const Icon(Icons.refresh_rounded),
          label: Text('$refreshCostLabel원'),
        ),
      ],
    );
  }
}

class _HiredDeveloperList extends StatelessWidget {
  const _HiredDeveloperList({
    required this.developers,
    required this.showPayrollRiskOnly,
    required this.payrollRiskDeveloperCount,
    required this.onShowPayrollRiskOnlyChanged,
    required this.onFire,
    required this.onPayrollPriorityChanged,
    required this.onRepayPayrollDebt,
    required this.onDeveloperTap,
  });

  final List<DeveloperListItemUiModel> developers;
  final bool showPayrollRiskOnly;
  final int payrollRiskDeveloperCount;
  final ValueChanged<bool> onShowPayrollRiskOnlyChanged;
  final ValueChanged<DeveloperListItemUiModel> onFire;
  final void Function(String developerId, PayrollPriority priority)
  onPayrollPriorityChanged;
  final ValueChanged<DeveloperListItemUiModel> onRepayPayrollDebt;
  final ValueChanged<DeveloperListItemUiModel> onDeveloperTap;

  @override
  Widget build(BuildContext context) {
    if (developers.isEmpty) {
      if (showPayrollRiskOnly) {
        return _NoPayrollRiskDevelopers(
          onShowAll: () => onShowPayrollRiskOnlyChanged(false),
        );
      }
      return const EmptySection(
        icon: Icons.groups_2_outlined,
        title: '재직 중인 개발자가 없습니다.',
        message: '채용 후보에서 첫 개발자를 고용하세요.',
      );
    }

    final riskSummary = _PayrollRiskSummary.from(developers);
    final hasRiskBanner = riskSummary.hasRisk;
    return ListView.separated(
      key: const PageStorageKey('hired-developers'),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: developers.length + (hasRiskBanner ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (hasRiskBanner && index == 0) {
          return _PayrollRiskBanner(
            summary: riskSummary,
            showPayrollRiskOnly: showPayrollRiskOnly,
            payrollRiskDeveloperCount: payrollRiskDeveloperCount,
            onShowPayrollRiskOnlyChanged: onShowPayrollRiskOnlyChanged,
          );
        }
        final developer = developers[index - (hasRiskBanner ? 1 : 0)];
        return _DeveloperListItem(
          developer: developer,
          onTap: () => onDeveloperTap(developer),
          trailing: FilledButton.tonalIcon(
            onPressed: () => onFire(developer),
            icon: const Icon(Icons.person_remove_alt_1_rounded),
            label: const Text('해고'),
          ),
          bottom: _PayrollPriorityControl(
            developer: developer,
            onChanged: (priority) =>
                onPayrollPriorityChanged(developer.id, priority),
            onRepay: () => onRepayPayrollDebt(developer),
          ),
        );
      },
    );
  }
}

class _PayrollRiskBanner extends StatelessWidget {
  const _PayrollRiskBanner({
    required this.summary,
    required this.showPayrollRiskOnly,
    required this.payrollRiskDeveloperCount,
    required this.onShowPayrollRiskOnlyChanged,
  });

  final _PayrollRiskSummary summary;
  final bool showPayrollRiskOnly;
  final int payrollRiskDeveloperCount;
  final ValueChanged<bool> onShowPayrollRiskOnlyChanged;

  @override
  Widget build(BuildContext context) {
    final isDanger = summary.resignationRiskCount > 0;
    final color = isDanger ? AppColors.danger : AppColors.warning;
    final backgroundColor = isDanger
        ? const Color(0xFFFFECEE)
        : const Color(0xFFFFF6E8);
    final message = isDanger
        ? '퇴사 위험 ${summary.resignationRiskCount}명 · 체불 ${summary.debtCount}명'
        : '체불 ${summary.debtCount}명 · 가장 높은 체불률 ${summary.highestDebtRatioPercent}%';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Row(
        children: [
          Icon(
            isDanger
                ? Icons.warning_amber_rounded
                : Icons.notifications_active_outlined,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '급여 리스크',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonalIcon(
            onPressed: payrollRiskDeveloperCount > 0
                ? () => onShowPayrollRiskOnlyChanged(!showPayrollRiskOnly)
                : null,
            icon: Icon(
              showPayrollRiskOnly
                  ? Icons.groups_2_outlined
                  : Icons.warning_amber_rounded,
            ),
            label: Text(showPayrollRiskOnly ? '전체 보기' : '위험 직원 보기'),
          ),
        ],
      ),
    );
  }
}

class _NoPayrollRiskDevelopers extends StatelessWidget {
  const _NoPayrollRiskDevelopers({required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF7F3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                color: AppColors.code,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '위험 직원이 없습니다.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text('체불 중이거나 퇴사 카운트다운이 진행 중인 직원이 없습니다.'),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onShowAll,
              icon: const Icon(Icons.groups_2_outlined),
              label: const Text('전체 보기'),
            ),
          ],
        ),
      ),
    );
  }
}

final class _PayrollRiskSummary {
  const _PayrollRiskSummary({
    required this.debtCount,
    required this.resignationRiskCount,
    required this.highestDebtRatioPercent,
  });

  factory _PayrollRiskSummary.from(List<DeveloperListItemUiModel> developers) {
    var debtCount = 0;
    var resignationRiskCount = 0;
    var highestDebtRatioPercent = 0;
    for (final developer in developers) {
      if (developer.payrollDebtAmount <= 0) {
        continue;
      }
      debtCount += 1;
      if (developer.isPayrollResignationRisk) {
        resignationRiskCount += 1;
      }
      if (developer.payrollDebtRatioPercent > highestDebtRatioPercent) {
        highestDebtRatioPercent = developer.payrollDebtRatioPercent;
      }
    }

    return _PayrollRiskSummary(
      debtCount: debtCount,
      resignationRiskCount: resignationRiskCount,
      highestDebtRatioPercent: highestDebtRatioPercent,
    );
  }

  final int debtCount;
  final int resignationRiskCount;
  final int highestDebtRatioPercent;

  bool get hasRisk => debtCount > 0;
}

class _PayrollPriorityControl extends StatelessWidget {
  const _PayrollPriorityControl({
    required this.developer,
    required this.onChanged,
    required this.onRepay,
  });

  final DeveloperListItemUiModel developer;
  final ValueChanged<PayrollPriority> onChanged;
  final VoidCallback onRepay;

  @override
  Widget build(BuildContext context) {
    final debtStyle = _payrollDebtStyle(developer);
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
          Row(
            children: [
              const Icon(
                Icons.priority_high_rounded,
                size: 17,
                color: AppColors.warning,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  '체불 우선순위',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                developer.payrollPriorityLabel,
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
            child: SegmentedButton<PayrollPriority>(
              key: Key('payroll-priority-${developer.id}'),
              showSelectedIcon: false,
              selected: {developer.payrollPriority},
              segments: const [
                ButtonSegment(
                  value: PayrollPriority.early,
                  icon: Icon(Icons.arrow_upward_rounded, size: 16),
                  label: Text('먼저'),
                ),
                ButtonSegment(
                  value: PayrollPriority.normal,
                  icon: Icon(Icons.drag_handle_rounded, size: 16),
                  label: Text('기본'),
                ),
                ButtonSegment(
                  value: PayrollPriority.protected,
                  icon: Icon(Icons.shield_outlined, size: 16),
                  label: Text('보호'),
                ),
              ],
              onSelectionChanged: (selection) => onChanged(selection.single),
            ),
          ),
          if (developer.payrollDebtAmount > 0) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: debtStyle.backgroundColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: debtStyle.borderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          size: 18,
                          color: debtStyle.iconColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _payrollDebtText(developer),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FilledButton.tonal(
                      key: Key('repay-payroll-debt-${developer.id}'),
                      onPressed: developer.canRepayPayrollDebt ? onRepay : null,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('밀린 월급 지급'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _payrollDebtText(DeveloperListItemUiModel developer) {
  final countdown = developer.payrollResignationCountdownLabel;
  final base =
      '체불 ${developer.payrollDebtLabel}원 · ${developer.payrollDebtRatioLabel}';
  if (countdown.isEmpty) {
    return base;
  }
  return '$base · $countdown';
}

_PayrollDebtStyle _payrollDebtStyle(DeveloperListItemUiModel developer) {
  if (developer.isPayrollResignationRisk ||
      developer.payrollDebtRatioPercent >= 200) {
    return const _PayrollDebtStyle(
      backgroundColor: Color(0xFFFFECEE),
      borderColor: Color(0xFFF4B7BA),
      iconColor: AppColors.danger,
    );
  }
  if (developer.payrollDebtRatioPercent >= 100) {
    return const _PayrollDebtStyle(
      backgroundColor: Color(0xFFFFF0DF),
      borderColor: Color(0xFFF7C89A),
      iconColor: AppColors.warning,
    );
  }
  return const _PayrollDebtStyle(
    backgroundColor: Color(0xFFFFF8E8),
    borderColor: Color(0xFFF2DEAC),
    iconColor: AppColors.welfare,
  );
}

final class _PayrollDebtStyle {
  const _PayrollDebtStyle({
    required this.backgroundColor,
    required this.borderColor,
    required this.iconColor,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Color iconColor;
}

class _FireDeveloperDialog extends StatelessWidget {
  const _FireDeveloperDialog({required this.developer});

  final DeveloperListItemUiModel developer;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('개발자 해고'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${developer.name} 개발자를 해고할까요?'),
          const SizedBox(height: 12),
          _DialogCostRow(
            label: '퇴직금',
            value: '${developer.currentSalaryLabel}원',
          ),
          const SizedBox(height: 8),
          const Text('직원 평판이나 만족도 패널티는 없습니다.'),
          if (developer.fireDisabledReason != null) ...[
            const SizedBox(height: 12),
            Text(
              developer.fireDisabledReason!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: developer.canFire
              ? () => Navigator.of(context).pop(true)
              : null,
          child: const Text('해고'),
        ),
      ],
    );
  }
}

class _DialogCostRow extends StatelessWidget {
  const _DialogCostRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _DeveloperFilters extends StatelessWidget {
  const _DeveloperFilters({
    required this.selectedGrade,
    required this.selectedPart,
    required this.onGradeChanged,
    required this.onPartChanged,
  });

  final DeveloperGrade? selectedGrade;
  final DeveloperPart? selectedPart;
  final ValueChanged<DeveloperGrade?> onGradeChanged;
  final ValueChanged<DeveloperPart?> onPartChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Row(
        children: [
          Expanded(
            child: _FilterDropdown<DeveloperGrade>(
              label: '등급',
              value: selectedGrade,
              allLabel: '전체 등급',
              values: DeveloperGrade.values,
              itemLabel: (grade) => grade.name.toUpperCase(),
              onChanged: onGradeChanged,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _FilterDropdown<DeveloperPart>(
              label: '파트',
              value: selectedPart,
              allLabel: '전체 파트',
              values: DeveloperPart.values,
              itemLabel: _partLabel,
              onChanged: onPartChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.allLabel,
    required this.values,
    required this.itemLabel,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final String allLabel;
  final List<T> values;
  final String Function(T value) itemLabel;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T?>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        floatingLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text(allLabel)),
        for (final item in values)
          DropdownMenuItem<T?>(value: item, child: Text(itemLabel(item))),
      ],
      onChanged: onChanged,
    );
  }
}

class _CandidateList extends StatelessWidget {
  const _CandidateList({
    required this.candidates,
    required this.isRefreshing,
    required this.onCandidateTap,
  });

  final List<DeveloperListItemUiModel> candidates;
  final bool isRefreshing;
  final ValueChanged<DeveloperListItemUiModel> onCandidateTap;

  @override
  Widget build(BuildContext context) {
    if (isRefreshing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (candidates.isEmpty) {
      return const EmptySection(
        icon: Icons.filter_alt_off_outlined,
        title: '조건에 맞는 개발자가 없습니다.',
        message: '등급 또는 파트 조건을 변경하세요.',
      );
    }

    return ListView.separated(
      key: const PageStorageKey('developer-candidates'),
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: candidates.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final developer = candidates[index];
        return _DeveloperListItem(
          developer: developer,
          onTap: () => onCandidateTap(developer),
        );
      },
    );
  }
}

class _DeveloperListItem extends StatelessWidget {
  const _DeveloperListItem({
    required this.developer,
    this.onTap,
    this.trailing,
    this.bottom,
  });

  final DeveloperListItemUiModel developer;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final gradeColor = _gradeColor(developer.gradeLabel);
    return Card(
      child: InkWell(
        key: Key('developer-${developer.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: gradeColor.withValues(alpha: 0.14),
                    child: Text(
                      developer.name.substring(0, 1),
                      style: TextStyle(
                        color: gradeColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          developer.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: [
                            Pill(
                              label: developer.gradeLabel,
                              color: gradeColor,
                            ),
                            for (final part in developer.parts)
                              Pill(label: part, color: AppColors.progress),
                            if (developer.welfarePenaltyLabel
                                case final penaltyLabel?)
                              Pill(
                                key: Key('welfare-penalty-${developer.id}'),
                                label: penaltyLabel,
                                color: AppColors.danger,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  trailing ??
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                ],
              ),
              const SizedBox(height: 14),
              _DeveloperStatBars(
                developer: developer,
                maxValues: _DeveloperStatMaxValues.forGrade(
                  developer.gradeLabel,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    developer.isHired
                        ? Icons.payments_outlined
                        : Icons.handshake_outlined,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    developer.isHired
                        ? '인건비 ${developer.currentPayrollCostPerSecondLabel}'
                        : '고용 비용 ${developer.hireCostLabel}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (developer.traits.isNotEmpty) ...[
                    const Spacer(),
                    Flexible(
                      child: Text(
                        developer.traits.first.name,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (bottom case final bottom?) ...[
                const SizedBox(height: 12),
                bottom,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeveloperStatBars extends StatelessWidget {
  const _DeveloperStatBars({required this.developer, required this.maxValues});

  final DeveloperListItemUiModel developer;
  final _DeveloperStatMaxValues maxValues;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DeveloperStatBar(
          label: '코드 생산량',
          valueLabel: developer.currentCodePerSecondLabel,
          value: developer.currentCodePerSecond,
          maxValue: maxValues.codePerSecond,
          color: AppColors.code,
        ),
        const SizedBox(height: 7),
        _DeveloperStatBar(
          label: '월급 부담',
          valueLabel: developer.currentSalaryLabel,
          value: developer.currentSalary,
          maxValue: maxValues.salary,
          color: AppColors.money,
        ),
        const SizedBox(height: 7),
        _DeveloperStatBar(
          label: '스트레스',
          valueLabel: developer.currentStressLabel,
          value: developer.currentStress,
          maxValue: maxValues.stress,
          color: AppColors.warning,
        ),
      ],
    );
  }
}

class _DeveloperStatBar extends StatelessWidget {
  const _DeveloperStatBar({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  final String label;
  final String valueLabel;
  final int value;
  final int maxValue;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 74,
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: ratio,
              backgroundColor: const Color(0xFFE8EEF7),
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 68,
          child: Text(
            valueLabel,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeveloperStatMaxValues {
  const _DeveloperStatMaxValues({
    required this.codePerSecond,
    required this.salary,
    required this.stress,
  });

  final int codePerSecond;
  final int salary;
  final int stress;

  static _DeveloperStatMaxValues forGrade(String gradeLabel) {
    return switch (gradeLabel) {
      'S' => const _DeveloperStatMaxValues(
        codePerSecond: 350,
        salary: 25000,
        stress: 160,
      ),
      'A' => const _DeveloperStatMaxValues(
        codePerSecond: 160,
        salary: 8000,
        stress: 100,
      ),
      'B' => const _DeveloperStatMaxValues(
        codePerSecond: 70,
        salary: 2000,
        stress: 60,
      ),
      'C' => const _DeveloperStatMaxValues(
        codePerSecond: 25,
        salary: 600,
        stress: 25,
      ),
      _ => const _DeveloperStatMaxValues(
        codePerSecond: 10,
        salary: 200,
        stress: 10,
      ),
    };
  }
}

class _DeveloperDetailsSheet extends StatelessWidget {
  const _DeveloperDetailsSheet({required this.developer, required this.onHire});

  final DeveloperListItemUiModel developer;
  final Future<void> Function()? onHire;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    developer.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                Pill(
                  label: developer.gradeLabel,
                  color: _gradeColor(developer.gradeLabel),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final part in developer.parts)
                  Pill(label: part, color: AppColors.progress),
              ],
            ),
            const SizedBox(height: 22),
            _CurrentDeveloperSummary(developer: developer),
            const SizedBox(height: 12),
            _WelfareComparisonPanel(comparison: developer.welfareComparison),
            const SizedBox(height: 12),
            _PayrollStatusPanel(developer: developer),
            const SizedBox(height: 12),
            _DetailRow(label: '기본 코드 생산량', value: developer.codePerSecondLabel),
            _DetailRow(label: '기본 월급', value: developer.salaryLabel),
            _DetailRow(label: '기본 필요 복지', value: developer.stressLabel),
            if (!developer.isHired)
              _DetailRow(label: '고용 비용', value: developer.hireCostLabel),
            const SizedBox(height: 18),
            Text('특성', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (developer.traits.isEmpty)
              const Text('특성 없음')
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final trait in developer.traits)
                    _TraitChip(
                      trait: trait,
                      onTap: () => _showTraitDetails(context, trait),
                    ),
                ],
              ),
            if (!developer.isHired) ...[
              const SizedBox(height: 24),
              if (developer.disabledReason != null) ...[
                Text(
                  developer.disabledReason!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onHire,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('고용'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showTraitDetails(BuildContext context, DeveloperTraitUiModel trait) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => _TraitDetailsSheet(trait: trait),
    );
  }
}

class _CurrentDeveloperSummary extends StatelessWidget {
  const _CurrentDeveloperSummary({required this.developer});

  final DeveloperListItemUiModel developer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '현재 적용 수치',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _CurrentMetric(
                  label: '코드 생산량',
                  value: developer.currentCodePerSecondLabel,
                  icon: Icons.data_object_rounded,
                  color: AppColors.code,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CurrentMetric(
                  label: '월급',
                  value: developer.currentSalaryLabel,
                  icon: Icons.payments_outlined,
                  color: AppColors.money,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CurrentMetric(
                  label: '필요 복지',
                  value: developer.currentStressLabel,
                  icon: Icons.sentiment_satisfied_alt_rounded,
                  color: AppColors.welfare,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final label in developer.codeAdjustmentLabels)
                Pill(label: label, color: AppColors.code),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurrentMetric extends StatelessWidget {
  const _CurrentMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _WelfareComparisonPanel extends StatelessWidget {
  const _WelfareComparisonPanel({required this.comparison});

  final WelfareComparisonUiModel comparison;

  @override
  Widget build(BuildContext context) {
    final color = comparison.isEnough ? AppColors.code : AppColors.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: comparison.isEnough
            ? const Color(0xFFF7FBF9)
            : const Color(0xFFFFFAEF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_border_rounded, size: 18, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  comparison.message,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              minHeight: 9,
              value: comparison.progress,
              backgroundColor: const Color(0xFFE8EEF7),
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '현재 복지 ${comparison.currentWelfareLabel}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                '요구 ${comparison.requiredWelfareLabel}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PayrollStatusPanel extends StatelessWidget {
  const _PayrollStatusPanel({required this.developer});

  final DeveloperListItemUiModel developer;

  @override
  Widget build(BuildContext context) {
    final isDanger =
        developer.isPayrollResignationRisk ||
        developer.payrollDebtRatioPercent >= 200;
    final hasDebt = developer.payrollDebtAmount > 0;
    final color = isDanger
        ? AppColors.danger
        : (hasDebt ? AppColors.warning : AppColors.money);
    final backgroundColor = isDanger
        ? const Color(0xFFFFECEE)
        : (hasDebt ? const Color(0xFFFFFAEF) : const Color(0xFFFFFBF2));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.payments_outlined, size: 18, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '급여 상태 · ${developer.payrollStatusLabel}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PayrollMetric(
                  label: '월급',
                  value: developer.currentSalaryLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PayrollMetric(
                  label: '초당 인건비',
                  value: developer.currentPayrollCostPerSecondLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PayrollMetric(
                  label: '체불 금액',
                  value: developer.payrollDebtLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PayrollMetric(
                  label: '체불률',
                  value: developer.payrollDebtRatioLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            developer.payrollStatusDescription,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayrollMetric extends StatelessWidget {
  const _PayrollMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _TraitChip extends StatelessWidget {
  const _TraitChip({required this.trait, required this.onTap});

  final DeveloperTraitUiModel trait;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Pill(label: trait.name, color: AppColors.welfare),
    );
  }
}

class _TraitDetailsSheet extends StatelessWidget {
  const _TraitDetailsSheet({required this.trait});

  final DeveloperTraitUiModel trait;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFFEAF1),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.welfare,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    trait.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              trait.description,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Text('효과', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final effect in trait.effectLabels)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: AppColors.code,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(effect)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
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

class _DeveloperLoadError extends StatelessWidget {
  const _DeveloperLoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 42,
              color: AppColors.danger,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('다시 시도'),
            ),
          ],
        ),
      ),
    );
  }
}

String _partLabel(DeveloperPart part) {
  return switch (part) {
    DeveloperPart.android => 'Android',
    DeveloperPart.ios => 'iOS',
    DeveloperPart.web => '웹',
    DeveloperPart.server => '서버',
  };
}

Color _gradeColor(String grade) {
  return switch (grade) {
    'C' => AppColors.code,
    'B' => AppColors.progress,
    'A' => const Color(0xFF9B72CF),
    'S' => const Color(0xFFC99B2E),
    _ => AppColors.textSecondary,
  };
}
