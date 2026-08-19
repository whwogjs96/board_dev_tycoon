import 'dart:async';

import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/main_shell/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoardDevTycoonBootstrap());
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

class BoardDevTycoonBootstrap extends StatefulWidget {
  const BoardDevTycoonBootstrap({
    super.key,
    this.createDependencies = AppDependencies.create,
  });

  final AppDependencies Function() createDependencies;

  @override
  State<BoardDevTycoonBootstrap> createState() =>
      _BoardDevTycoonBootstrapState();
}

class _BoardDevTycoonBootstrapState extends State<BoardDevTycoonBootstrap> {
  AppDependencies? _dependencies;
  Object? _startupError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _createDependencies());
  }

  void _createDependencies() {
    if (!mounted || _dependencies != null) {
      return;
    }

    try {
      final dependencies = widget.createDependencies();
      setState(() => _dependencies = dependencies);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_restoreGameSession(dependencies));
        }
      });
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription('앱을 시작하는 중 오류가 발생했습니다.'),
        ),
      );
      if (mounted) {
        setState(() {
          _startupError = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = _dependencies;
    if (dependencies != null) {
      return BoardDevTycoonApp(dependencies: dependencies);
    }

    return _StartupApp(error: _startupError);
  }
}

class _StartupApp extends StatelessWidget {
  const _StartupApp({this.error});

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
