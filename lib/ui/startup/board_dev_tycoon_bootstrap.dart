import 'package:flutter/material.dart';

import '../../config/dependencies.dart';
import '../app/board_dev_tycoon_app.dart';
import 'startup_screen.dart';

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
  bool _isReady = false;
  bool _isStarting = false;
  bool _isSettling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _createDependencies());
  }

  Future<void> _createDependencies() async {
    if (!mounted || _isStarting || _isReady) {
      return;
    }
    setState(() {
      _isStarting = true;
      _startupError = null;
      _isSettling = false;
    });
    AppDependencies? attempt;
    try {
      attempt = widget.createDependencies();
      _dependencies = attempt;
      await attempt.restoreGameSessionAndStartRuntime(
        onSettling: () {
          if (mounted) setState(() => _isSettling = true);
        },
      );
      if (mounted) setState(() => _isReady = true);
    } on Object catch (error, stackTrace) {
      attempt?.dispose();
      _dependencies = null;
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
    } finally {
      _isStarting = false;
    }
  }

  @override
  void dispose() {
    // Once ready, BoardDevTycoonApp owns shutdown and flushing.
    if (!_isReady) _dependencies?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = _dependencies;
    if (_isReady && dependencies != null) {
      return BoardDevTycoonApp(dependencies: dependencies);
    }

    return StartupScreen(
      error: _startupError,
      isSettling: _isSettling,
      onRetry: _createDependencies,
    );
  }
}
