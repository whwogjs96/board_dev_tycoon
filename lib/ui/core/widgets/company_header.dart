import 'package:flutter/material.dart';

import '../../../domain/models/game_log_entry.dart';
import '../../main_shell/main_shell_ui_state.dart';
import '../themes/app_theme.dart';

class CompanyHeader extends StatelessWidget {
  const CompanyHeader({
    super.key,
    required this.moneyLabel,
    required this.netIncomeLabel,
    required this.welfareScoreLabel,
    required this.payrollExpenseLabel,
    required this.riskLevel,
    required this.riskLabel,
    required this.riskDetailLabel,
    this.onRiskPressed,
    required this.logs,
    this.hasUnreadLogs = false,
    this.onNotificationsOpened,
  });

  final String moneyLabel;
  final String netIncomeLabel;
  final String welfareScoreLabel;
  final String payrollExpenseLabel;
  final HeaderRiskLevel riskLevel;
  final String riskLabel;
  final String riskDetailLabel;
  final VoidCallback? onRiskPressed;
  final List<GameLogUiModel> logs;
  final bool hasUnreadLogs;
  final VoidCallback? onNotificationsOpened;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDF4ED),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.terminal_rounded,
                    color: AppColors.code,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '갈굼소프트',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '1인 개발실 · 창업 1일차',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '알림',
                  onPressed: () => _showNotifications(context),
                  icon: Badge(
                    isLabelVisible: hasUnreadLogs,
                    smallSize: 7,
                    backgroundColor: AppColors.warning,
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _StatusStrip(
              moneyLabel: moneyLabel,
              netIncomeLabel: netIncomeLabel,
              welfareScoreLabel: welfareScoreLabel,
              payrollExpenseLabel: payrollExpenseLabel,
              riskLevel: riskLevel,
              riskLabel: riskLabel,
              riskDetailLabel: riskDetailLabel,
              onRiskPressed: onRiskPressed,
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    onNotificationsOpened?.call();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('알림', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 18),
              if (logs.isEmpty)
                const _EmptyLogState()
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: logs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, indent: 52),
                    itemBuilder: (context, index) => _LogTile(log: logs[index]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLogState extends StatelessWidget {
  const _EmptyLogState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textSecondary,
              size: 34,
            ),
            SizedBox(height: 10),
            Text(
              '아직 기록된 알림이 없습니다.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.log});

  final GameLogUiModel log;

  @override
  Widget build(BuildContext context) {
    final style = _logStyle(log.category);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: style.backgroundColor,
        child: Icon(style.icon, color: style.iconColor),
      ),
      title: Text(
        log.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(log.message, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text(
        log.timeLabel,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    );
  }
}

_LogStyle _logStyle(GameLogCategory category) {
  return switch (category) {
    GameLogCategory.project => const _LogStyle(
      icon: Icons.folder_copy_outlined,
      iconColor: AppColors.code,
      backgroundColor: Color(0xFFDDF4ED),
    ),
    GameLogCategory.developer => const _LogStyle(
      icon: Icons.person_add_alt_1_rounded,
      iconColor: AppColors.welfare,
      backgroundColor: Color(0xFFFFEAF1),
    ),
    GameLogCategory.company => const _LogStyle(
      icon: Icons.apartment_rounded,
      iconColor: AppColors.money,
      backgroundColor: Color(0xFFFFF2CC),
    ),
    GameLogCategory.payroll => const _LogStyle(
      icon: Icons.payments_outlined,
      iconColor: AppColors.warning,
      backgroundColor: Color(0xFFFFEEDB),
    ),
    GameLogCategory.welfare => const _LogStyle(
      icon: Icons.sentiment_satisfied_alt_rounded,
      iconColor: AppColors.welfare,
      backgroundColor: Color(0xFFFFEAF1),
    ),
    GameLogCategory.equipment => const _LogStyle(
      icon: Icons.computer_rounded,
      iconColor: AppColors.code,
      backgroundColor: Color(0xFFDDF4ED),
    ),
    GameLogCategory.incentive => const _LogStyle(
      icon: Icons.bolt_rounded,
      iconColor: AppColors.money,
      backgroundColor: Color(0xFFFFF2CC),
    ),
    GameLogCategory.system => const _LogStyle(
      icon: Icons.info_outline_rounded,
      iconColor: AppColors.textSecondary,
      backgroundColor: Color(0xFFF2F4F7),
    ),
  };
}

class _LogStyle {
  const _LogStyle({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.moneyLabel,
    required this.netIncomeLabel,
    required this.welfareScoreLabel,
    required this.payrollExpenseLabel,
    required this.riskLevel,
    required this.riskLabel,
    required this.riskDetailLabel,
    required this.onRiskPressed,
  });

  final String moneyLabel;
  final String netIncomeLabel;
  final String welfareScoreLabel;
  final String payrollExpenseLabel;
  final HeaderRiskLevel riskLevel;
  final String riskLabel;
  final String riskDetailLabel;
  final VoidCallback? onRiskPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RiskBanner(
          level: riskLevel,
          label: riskLabel,
          detailLabel: riskDetailLabel,
          onPressed: onRiskPressed,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatusItem(
                icon: Icons.paid_outlined,
                label: '보유 자금',
                value: moneyLabel,
                color: AppColors.money,
              ),
            ),
            _StatusDivider(),
            Expanded(
              child: _StatusItem(
                icon: Icons.trending_up_rounded,
                label: '순수익',
                value: netIncomeLabel,
                color: netIncomeLabel.startsWith('-')
                    ? AppColors.danger
                    : AppColors.code,
              ),
            ),
            _StatusDivider(),
            Expanded(
              child: _StatusItem(
                icon: Icons.sentiment_satisfied_alt_rounded,
                label: '복지',
                value: welfareScoreLabel,
                color: AppColors.welfare,
              ),
            ),
            _StatusDivider(),
            Expanded(
              child: _StatusItem(
                icon: Icons.schedule_rounded,
                label: '월급',
                value: payrollExpenseLabel,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RiskBanner extends StatelessWidget {
  const _RiskBanner({
    required this.level,
    required this.label,
    required this.detailLabel,
    required this.onPressed,
  });

  final HeaderRiskLevel level;
  final String label;
  final String detailLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = _riskStyle(level);
    return Semantics(
      button: onPressed != null,
      label: '위험 상태 $label $detailLabel',
      child: Material(
        color: style.backgroundColor,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: style.borderColor),
            ),
            child: Row(
              children: [
                Icon(style.icon, size: 18, color: style.foregroundColor),
                const SizedBox(width: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: style.foregroundColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detailLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onPressed != null) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  _RiskStyle _riskStyle(HeaderRiskLevel level) {
    return switch (level) {
      HeaderRiskLevel.danger => const _RiskStyle(
        icon: Icons.error_outline_rounded,
        foregroundColor: AppColors.danger,
        backgroundColor: Color(0xFFFFEEEE),
        borderColor: Color(0xFFF4C3C5),
      ),
      HeaderRiskLevel.warning => const _RiskStyle(
        icon: Icons.warning_amber_rounded,
        foregroundColor: AppColors.warning,
        backgroundColor: Color(0xFFFFF3E8),
        borderColor: Color(0xFFF7D3B8),
      ),
      HeaderRiskLevel.stable => const _RiskStyle(
        icon: Icons.check_circle_outline_rounded,
        foregroundColor: AppColors.code,
        backgroundColor: Color(0xFFEAF7F3),
        borderColor: Color(0xFFC5E8DC),
      ),
    };
  }
}

class _RiskStyle {
  const _RiskStyle({
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;
}

class _StatusItem extends StatelessWidget {
  const _StatusItem({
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
    return Semantics(
      label: '$label $value',
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDivider extends StatelessWidget {
  const _StatusDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: AppColors.border,
    );
  }
}
