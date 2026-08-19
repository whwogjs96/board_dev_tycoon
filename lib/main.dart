import 'package:flutter/material.dart';

import 'ui/startup/board_dev_tycoon_bootstrap.dart';

export 'ui/app/board_dev_tycoon_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BoardDevTycoonBootstrap());
}
