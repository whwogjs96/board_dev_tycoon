import 'dart:convert';

import 'package:flutter/services.dart';

class JsonAssetService {
  JsonAssetService({AssetBundle? assetBundle})
    : _assetBundle = assetBundle ?? rootBundle;

  final AssetBundle _assetBundle;

  Future<Map<String, Object?>> loadObject(String assetPath) async {
    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson);

    if (decoded is! Map<String, Object?>) {
      throw FormatException('JSON 최상위 값은 객체여야 합니다.', assetPath);
    }
    return Map.unmodifiable(decoded);
  }

  Future<List<Map<String, Object?>>> loadObjectList(String assetPath) async {
    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson);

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
