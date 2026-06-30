import 'dart:convert';
import 'dart:isolate';

final class BackgroundJsonCodec {
  const BackgroundJsonCodec({this.useBackground = true});

  final bool useBackground;

  Future<Object?> decode(String source) {
    if (!useBackground) {
      return Future.value(jsonDecode(source));
    }
    return Isolate.run(() => jsonDecode(source));
  }

  Future<String> encode(Object? value) {
    if (!useBackground) {
      return Future.value(jsonEncode(value));
    }
    return Isolate.run(() => jsonEncode(value));
  }
}
