import 'dart:convert';
import 'dart:isolate';

typedef BackgroundJsonDecode = Future<Object?> Function(String source);
typedef BackgroundJsonEncode = Future<String> Function(Object? value);

final class BackgroundJsonCodec {
  const BackgroundJsonCodec({
    this.useBackground = true,
    this.backgroundDecodeThresholdChars = 64 * 1024,
    this.timeout = const Duration(seconds: 2),
    BackgroundJsonDecode? backgroundDecode,
    BackgroundJsonEncode? backgroundEncode,
  }) : _backgroundDecode = backgroundDecode,
       _backgroundEncode = backgroundEncode;

  final bool useBackground;
  final int backgroundDecodeThresholdChars;
  final Duration timeout;
  final BackgroundJsonDecode? _backgroundDecode;
  final BackgroundJsonEncode? _backgroundEncode;

  Future<Object?> decode(String source) {
    if (!useBackground || source.length < backgroundDecodeThresholdChars) {
      return Future.value(jsonDecode(source));
    }
    final runner = _backgroundDecode ?? _decodeInBackground;
    return runner(source).timeout(timeout, onTimeout: () => jsonDecode(source));
  }

  Future<String> encode(Object? value) {
    if (!useBackground) {
      return Future.value(jsonEncode(value));
    }
    final runner = _backgroundEncode ?? _encodeInBackground;
    return runner(value).timeout(timeout, onTimeout: () => jsonEncode(value));
  }

  static Future<Object?> _decodeInBackground(String source) {
    return Isolate.run(() => jsonDecode(source));
  }

  static Future<String> _encodeInBackground(Object? value) {
    return Isolate.run(() => jsonEncode(value));
  }
}
