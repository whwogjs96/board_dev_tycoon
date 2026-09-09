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
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null) {
      _handleLifecycleState(lifecycleState);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _handleLifecycleState(state);
  }

  void _handleLifecycleState(AppLifecycleState state) {
    final controller = widget.dependencies.gameRuntimeLifecycleController;
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(
          _runLifecycleOperation(controller.resume(), '백그라운드 정산 중 오류가 발생했습니다.'),
        );
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        unawaited(
          _runLifecycleOperation(
            controller.enterBackground(),
            '백그라운드 진입 상태를 저장하는 중 오류가 발생했습니다.',
          ),
        );
        break;
      case AppLifecycleState.inactive:
        break;
    }
  }

  Future<void> _runLifecycleOperation(
    Future<void> operation,
    String errorDescription,
  ) async {
    try {
      await operation;
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription(errorDescription),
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
      home: ListenableBuilder(
        listenable: widget.dependencies.gameRuntimeLifecycleController,
        builder: (context, _) {
          final isResuming =
              widget.dependencies.gameRuntimeLifecycleController.isResuming;
          return Stack(
            children: [
              AbsorbPointer(
                absorbing: isResuming,
                child: MainShellScreen(
                  viewModel: widget.dependencies.mainShellViewModel,
                  developersViewModel: widget.dependencies.developersViewModel,
                  projectsViewModel: widget.dependencies.projectsViewModel,
                  workspaceViewModel: widget.dependencies.workspaceViewModel,
                  companyViewModel: widget.dependencies.companyViewModel,
                  settingsViewModel: widget.dependencies.settingsViewModel,
                  welfareExpenseNotifications:
                      widget.dependencies.welfareExpenseService.notifications,
                ),
              ),
              if (isResuming)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: LinearProgressIndicator(
                      key: Key('background-settlement-progress'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
