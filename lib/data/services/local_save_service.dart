import 'dart:convert';

import '../models/game_save_dto.dart';
import 'string_key_value_store.dart';

class LocalSaveService {
  const LocalSaveService(this._store);

  static const saveKey = 'board_dev_tycoon.game_save';

  final StringKeyValueStore _store;

  Future<void> save(GameSaveDto saveData) {
    return _store.setString(saveKey, jsonEncode(saveData.toJson()));
  }

  Future<GameSaveDto?> load() async {
    final rawJson = await _store.getString(saveKey);
    if (rawJson == null) {
      return null;
    }

    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('저장 데이터의 최상위 값은 객체여야 합니다.');
    }
    return GameSaveDto.fromJson(decoded);
  }

  Future<void> clear() => _store.remove(saveKey);
}
