import 'package:flutter/services.dart';

import 'background_json_codec.dart';

class JsonAssetService {
  JsonAssetService({
    AssetBundle? assetBundle,
    BackgroundJsonCodec jsonCodec = const BackgroundJsonCodec(),
  }) : _assetBundle = assetBundle ?? rootBundle,
       _jsonCodec = jsonCodec;

  final AssetBundle _assetBundle;
  final BackgroundJsonCodec _jsonCodec;

  Future<Map<String, Object?>> loadObject(String assetPath) async {
    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = await _jsonCodec.decode(rawJson);

    if (decoded is! Map<String, Object?>) {
      throw FormatException('JSON 최상위 값은 객체여야 합니다.', assetPath);
    }
    return Map.unmodifiable(decoded);
  }

  Future<List<Map<String, Object?>>> loadObjectList(String assetPath) async {
    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = await _jsonCodec.decode(rawJson);

    if (decoded is! List<Object?>) {
      throw FormatException('JSON 최상위 값은 배열이어야 합니다.', assetPath);
    }

    return List.unmodifiable(
      decoded.indexed.map((entry) {
        final (index, value) = entry;
        if (value is! Map<String, Object?>) {
          throw FormatException('배열의 $index번째 값은 JSON 객체여야 합니다.', assetPath);
        }
        return Map<String, Object?>.unmodifiable(value);
      }),
    );
  }
}
