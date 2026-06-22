import 'package:flutter/material.dart';

import '../themes/app_theme.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({
    super.key,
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

class EmptySection extends StatelessWidget {
  const EmptySection({
    super.key,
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
