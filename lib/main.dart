import 'dart:async';

import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/main_shell/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.create();
  runApp(BoardDevTycoonApp(dependencies: dependencies));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_restoreGameSession(dependencies));
  });
}

Future<void> _restoreGameSession(AppDependencies dependencies) async {
  try {
    final result = await dependencies.restoreGameSession();
    dependencies.mainShellViewModel.showOfflineSettlement(result);
  } on Object catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        context: ErrorDescription('게임 세션을 복원하는 중 오류가 발생했습니다.'),
      ),
    );
  } finally {
    dependencies.startRuntimeServices();
  }
}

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
    unawaited(_flushGameSession());
    widget.dependencies.dispose();
    super.dispose();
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
