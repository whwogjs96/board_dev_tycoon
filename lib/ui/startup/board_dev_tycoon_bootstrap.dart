import 'dart:async';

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
          unawaited(_restoreGameSessionAndStartRuntime(dependencies));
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

  Future<void> _restoreGameSessionAndStartRuntime(
    AppDependencies dependencies,
  ) async {
    try {
      await dependencies.restoreGameSessionAndStartRuntime();
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          context: ErrorDescription('게임 세션을 복원하는 중 오류가 발생했습니다.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = _dependencies;
    if (dependencies != null) {
      return BoardDevTycoonApp(dependencies: dependencies);
    }

    return StartupScreen(error: _startupError);
  }
}
