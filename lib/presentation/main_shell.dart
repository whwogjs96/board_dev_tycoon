import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  int _projectProgress = 0;

  static const _destinations = <_AppDestination>[
    _AppDestination('작업실', Icons.code_rounded),
    _AppDestination('프로젝트', Icons.folder_copy_outlined),
    _AppDestination('개발자', Icons.groups_2_outlined),
    _AppDestination('회사', Icons.apartment_rounded),
  ];

  void _writeCode() {
    setState(() {
      _projectProgress = _projectProgress < 100 ? _projectProgress + 1 : 100;
    });
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      WorkspaceScreen(progress: _projectProgress, onWriteCode: _writeCode),
      const ProjectsScreen(),
      const DevelopersScreen(),
      const CompanyScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 900;
        final content = Column(
          children: [
            const _CompanyHeader(),
            Expanded(
              child: IndexedStack(index: _selectedIndex, children: pages),
            ),
          ],
        );

        return Scaffold(
          body: SafeArea(
            child: useRail
                ? Row(
                    children: [
                      _AppNavigationRail(
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: _selectTab,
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
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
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
  }
}

class _CompanyHeader extends StatelessWidget {
  const _CompanyHeader();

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
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _StatusStrip(),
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
  const _StatusStrip();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _StatusItem(
            icon: Icons.paid_outlined,
            label: '보유 자금',
            value: '0',
            color: AppColors.money,
          ),
        ),
        _StatusDivider(),
        Expanded(
          child: _StatusItem(
            icon: Icons.trending_up_rounded,
            label: '순수익',
            value: '+0/s',
            color: AppColors.code,
          ),
        ),
        _StatusDivider(),
        Expanded(
          child: _StatusItem(
            icon: Icons.sentiment_satisfied_alt_rounded,
            label: '복지',
            value: '0',
            color: AppColors.welfare,
          ),
        ),
        _StatusDivider(),
        Expanded(
          child: _StatusItem(
            icon: Icons.schedule_rounded,
            label: '월급',
            value: '--:--',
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

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({
    super.key,
    required this.progress,
    required this.onWriteCode,
  });

  final int progress;
  final VoidCallback onWriteCode;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: const PageStorageKey('workspace'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          sliver: SliverList.list(
            children: [
              const _PageHeading(
                title: '오늘도 코드를 밀어 넣어볼까요?',
                subtitle: '초급 외주는 혼자서도 바로 시작할 수 있어요.',
              ),
              const SizedBox(height: 18),
              const _CodeFlowPanel(),
              const SizedBox(height: 12),
              _ProjectPanel(progress: progress),
              const SizedBox(height: 18),
              _CodeButton(onPressed: onWriteCode),
              const SizedBox(height: 16),
              const _OperationSummary(),
            ],
          ),
        ),
      ],
    );
  }
}

class _CodeFlowPanel extends StatelessWidget {
  const _CodeFlowPanel();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.hub_outlined, size: 19, color: AppColors.code),
                SizedBox(width: 8),
                Text('코드 생산 흐름', style: TextStyle(fontWeight: FontWeight.w800)),
                Spacer(),
                _Pill(label: '안정', color: AppColors.code),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                Expanded(
                  child: _FlowMetric(label: '생산', value: '0/s'),
                ),
                Icon(Icons.arrow_forward_rounded, color: AppColors.inactive),
                Expanded(
                  child: _FlowMetric(label: '유지', value: '0/s'),
                ),
                Icon(Icons.arrow_forward_rounded, color: AppColors.inactive),
                Expanded(
                  child: _FlowMetric(label: '프로젝트', value: '0/s'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowMetric extends StatelessWidget {
  const _FlowMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ProjectPanel extends StatelessWidget {
  const _ProjectPanel({required this.progress});

  final int progress;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _Pill(label: '초급', color: AppColors.progress),
                SizedBox(width: 6),
                _Pill(label: '외주', color: AppColors.money),
                Spacer(),
                Text(
                  'D',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('랜딩 페이지 제작', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 5),
            const Text('직원 없이 가능 · 플레이어 직접 작업'),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress / 100,
                backgroundColor: const Color(0xFFE8EEF7),
                color: AppColors.progress,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '$progress / 100 코드',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                const Text(
                  '완료 보상 300',
                  style: TextStyle(
                    color: AppColors.money,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeButton extends StatelessWidget {
  const _CodeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: FilledButton(
        key: const Key('write-code-button'),
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.code,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.keyboard_alt_outlined, size: 28),
            SizedBox(height: 7),
            Text(
              '코드 작성',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(
              '+1 코드',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationSummary extends StatelessWidget {
  const _OperationSummary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7DE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF4DF9D)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: AppColors.welfare),
          SizedBox(width: 10),
          Expanded(child: Text('첫 외주를 완료하면 개발자를 고용할 자금을 마련할 수 있어요.')),
        ],
      ),
    );
  }
}

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SectionScreen(
      storageKey: 'projects',
      heading: const _PageHeading(
        title: '프로젝트',
        subtitle: '외주로 자금을 모으고 자체 서비스를 운영하세요.',
      ),
      tabs: const ['외주', '개발', '운영'],
      child: const _EmptySection(
        icon: Icons.folder_open_rounded,
        title: '초급 외주 2개가 열려 있어요',
        message: '프로젝트 목록과 상세 선택 기능은 다음 단계에서 연결합니다.',
      ),
    );
  }
}

class DevelopersScreen extends StatelessWidget {
  const DevelopersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SectionScreen(
      storageKey: 'developers',
      heading: const _PageHeading(
        title: '개발자',
        subtitle: '팀의 생산량과 월급, 스트레스를 관리하세요.',
      ),
      tabs: const ['재직자 0/1', '채용 후보'],
      child: const _EmptySection(
        icon: Icons.person_search_outlined,
        title: '아직 혼자 일하고 있어요',
        message: '첫 외주를 완료하면 개발자를 채용할 수 있습니다.',
      ),
    );
  }
}

class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SectionScreen(
      storageKey: 'company',
      heading: const _PageHeading(
        title: '회사',
        subtitle: '복지와 장비를 개선해 더 좋은 팀을 만드세요.',
      ),
      tabs: const ['복지', '장비', '인센티브'],
      child: const _EmptySection(
        icon: Icons.chair_alt_outlined,
        title: '아직 구매한 복지가 없어요',
        message: '자금을 모으면 커피 머신과 업무 장비를 도입할 수 있습니다.',
      ),
    );
  }
}

class _SectionScreen extends StatelessWidget {
  const _SectionScreen({
    required this.storageKey,
    required this.heading,
    required this.tabs,
    required this.child,
  });

  final String storageKey;
  final Widget heading;
  final List<String> tabs;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: ListView(
        key: PageStorageKey(storageKey),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          heading,
          const SizedBox(height: 18),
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
              tabs: [for (final tab in tabs) Tab(text: tab)],
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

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
              child: Icon(icon, color: AppColors.code, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(subtitle),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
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
        for (final destination in _MainShellState._destinations)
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
