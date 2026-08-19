import 'dart:async';
import 'dart:convert';

import 'package:board_dev_tycoon/data/services/background_json_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackgroundJsonCodec', () {
    test('작은 JSON은 background decode를 호출하지 않는다', () async {
      final codec = BackgroundJsonCodec(
        backgroundDecodeThresholdChars: 1000,
        backgroundDecode: (_) => throw StateError('background called'),
      );

      final decoded = await codec.decode('{"name":"테스트"}');

      expect(decoded, {'name': '테스트'});
    });

    test('threshold 이상의 JSON은 background decode를 사용한다', () async {
      var called = false;
      final codec = BackgroundJsonCodec(
        backgroundDecodeThresholdChars: 1,
        backgroundDecode: (source) async {
          called = true;
          return jsonDecode(source);
        },
      );

      final decoded = await codec.decode('{"value":1}');

      expect(decoded, {'value': 1});
      expect(called, isTrue);
    });

    test('background decode가 멈추면 main isolate decode로 fallback한다', () async {
      final codec = BackgroundJsonCodec(
        backgroundDecodeThresholdChars: 1,
        timeout: const Duration(milliseconds: 1),
        backgroundDecode: (_) => Completer<Object?>().future,
      );

      final decoded = await codec.decode('{"value":2}');

      expect(decoded, {'value': 2});
    });

    test('background encode가 멈추면 main isolate encode로 fallback한다', () async {
      final codec = BackgroundJsonCodec(
        timeout: const Duration(milliseconds: 1),
        backgroundEncode: (_) => Completer<String>().future,
      );

      final encoded = await codec.encode({'value': 3});

      expect(jsonDecode(encoded), {'value': 3});
    });
  });
}
