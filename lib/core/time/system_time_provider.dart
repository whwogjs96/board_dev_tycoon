import 'dart:async';

import 'time_provider.dart';

class SystemTimeProvider implements TimeProvider {
  @override
  FutureOr<DateTime> nowUtc() {
    return DateTime.now().toUtc();
  }
}
