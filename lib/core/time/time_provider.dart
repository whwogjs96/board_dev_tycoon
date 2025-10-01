import 'dart:async';

abstract class TimeProvider {
  FutureOr<DateTime> nowUtc();
}
