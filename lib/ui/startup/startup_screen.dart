import 'package:flutter/material.dart';

import '../core/themes/app_theme.dart';

class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key, this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '개발자 갈궈서 부자되기',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: error == null
                    ? const _StartupLoadingContent()
                    : _StartupErrorContent(error: error),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupLoadingContent extends StatelessWidget {
  const _StartupLoadingContent();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.terminal_rounded, size: 56, color: AppColors.code),
        SizedBox(height: 24),
        CircularProgressIndicator(),
        SizedBox(height: 20),
        Text(
          '갈굼소프트 준비 중',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _StartupErrorContent extends StatelessWidget {
  const _StartupErrorContent({required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 56,
          color: AppColors.danger,
        ),
        const SizedBox(height: 20),
        const Text(
          '앱 시작 실패',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '$error',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
