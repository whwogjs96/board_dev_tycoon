import 'package:flutter/material.dart';

import '../themes/app_theme.dart';

class CompanyHeader extends StatelessWidget {
  const CompanyHeader({
    super.key,
    required this.moneyLabel,
    required this.netIncomeLabel,
    required this.welfareScoreLabel,
    required this.payrollExpenseLabel,
  });

  final String moneyLabel;
  final String netIncomeLabel;
  final String welfareScoreLabel;
  final String payrollExpenseLabel;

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
                  icon: const Badge(
                    smallSize: 7,
                    backgroundColor: AppColors.warning,
                    child: Icon(Icons.notifications_none_rounded),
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
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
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
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: Color(0xFFDDF4ED),
                  child: Icon(
                    Icons.rocket_launch_outlined,
                    color: AppColors.code,
                  ),
                ),
                title: Text('갈굼소프트 창업 완료'),
                subtitle: Text('첫 초급 외주를 완료해 회사 운영 자금을 마련하세요.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.moneyLabel,
    required this.netIncomeLabel,
    required this.welfareScoreLabel,
    required this.payrollExpenseLabel,
  });

  final String moneyLabel;
  final String netIncomeLabel;
  final String welfareScoreLabel;
  final String payrollExpenseLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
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
    );
  }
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
