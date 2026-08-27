import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/dependencies.dart';
import '../core/themes/app_theme.dart';
import '../main_shell/main_shell_screen.dart';

class BoardDevTycoonApp extends StatefulWidget {
  const BoardDevTycoonApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<BoardDevTycoonApp> createState() => _BoardDevTycoonAppState();
}

class _BoardDevTycoonAppState extends State<BoardDevTycoonApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_flushGameSession());
    }
  }

  Future<void> _flushGameSession() async {
    try {
      await widget.dependencies.gameSessionRepository.flush();
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription('게임 세션을 저장하는 중 오류가 발생했습니다.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final dependencies = widget.dependencies;
    unawaited(_shutdownDependencies(dependencies));
    super.dispose();
  }

  Future<void> _shutdownDependencies(AppDependencies dependencies) async {
    try {
      await dependencies.shutdown();
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription('앱을 종료하는 중 오류가 발생했습니다.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '개발자 갈궈서 부자되기',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: MainShellScreen(
        viewModel: widget.dependencies.mainShellViewModel,
        developersViewModel: widget.dependencies.developersViewModel,
        projectsViewModel: widget.dependencies.projectsViewModel,
        workspaceViewModel: widget.dependencies.workspaceViewModel,
        companyViewModel: widget.dependencies.companyViewModel,
        settingsViewModel: widget.dependencies.settingsViewModel,
        welfareExpenseNotifications:
            widget.dependencies.welfareExpenseService.notifications,
      ),
    );
  }
}
