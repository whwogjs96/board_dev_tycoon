import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/main_shell/main_shell_screen.dart';

void main() {
  runApp(const BoardDevTycoonApp());
}

class BoardDevTycoonApp extends StatefulWidget {
  const BoardDevTycoonApp({super.key});

  @override
  State<BoardDevTycoonApp> createState() => _BoardDevTycoonAppState();
}

class _BoardDevTycoonAppState extends State<BoardDevTycoonApp> {
  late final AppDependencies _dependencies;

  @override
  void initState() {
    super.initState();
    _dependencies = AppDependencies();
  }

  @override
  void dispose() {
    _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '개발자 갈궈서 부자되기',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: MainShellScreen(
        viewModel: _dependencies.mainShellViewModel,
        projectsViewModel: _dependencies.projectsViewModel,
        workspaceViewModel: _dependencies.workspaceViewModel,
      ),
    );
  }
}
