import 'package:flutter/material.dart';

import '../core/themes/app_theme.dart';
import '../core/widgets/page_heading.dart';
import 'settings_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});

  final SettingsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeading(title: '설정', subtitle: '알림과 게임 표시 옵션을 관리합니다.'),
              const SizedBox(height: 18),
              Expanded(
                child: ListView(
                  key: const PageStorageKey('settings'),
                  padding: const EdgeInsets.only(bottom: 28),
                  children: [
                    _SettingsSection(
                      title: '앱 알림 설정',
                      children: const [
                        _DisabledSettingsTile(
                          icon: Icons.notifications_none_rounded,
                          title: '기기 알림',
                          subtitle: 'OS 알림 연동은 준비 중',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _SettingsSection(
                      title: '게임 내 알림 설정',
                      children: [
                        _SwitchSettingsTile(
                          icon: Icons.chair_alt_outlined,
                          title: '복지 자동 비활성화 알림',
                          subtitle: '유지비 부족으로 복지가 꺼질 때 하단 알림 표시',
                          value: state.welfareAutoDisableNotificationsEnabled,
                          onChanged: (enabled) {
                            viewModel.setWelfareAutoDisableNotificationsEnabled(
                              enabled,
                            );
                            final message = viewModel.state.noticeMessage;
                            if (message == null) {
                              return;
                            }
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(content: Text(message)));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < children.length; index += 1) ...[
                children[index],
                if (index != children.length - 1)
                  const Divider(height: 1, indent: 56),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SwitchSettingsTile extends StatelessWidget {
  const _SwitchSettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppColors.code),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _DisabledSettingsTile extends StatelessWidget {
  const _DisabledSettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: false,
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      trailing: const Text(
        '준비 중',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}
