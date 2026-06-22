import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'presentation/main_shell.dart';

void main() {
  runApp(const BoardDevTycoonApp());
}

class BoardDevTycoonApp extends StatelessWidget {
  const BoardDevTycoonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '개발자 갈궈서 부자되기',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const MainShell(),
    );
  }
}
