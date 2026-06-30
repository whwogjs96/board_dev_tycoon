import '../models/game_save_dto.dart';
import 'background_json_codec.dart';
import 'string_key_value_store.dart';

class LocalSaveService {
  const LocalSaveService(
    this._store, {
    BackgroundJsonCodec jsonCodec = const BackgroundJsonCodec(),
  }) : _jsonCodec = jsonCodec;

  static const saveKey = 'board_dev_tycoon.game_save';

  final StringKeyValueStore _store;
  final BackgroundJsonCodec _jsonCodec;

  Future<void> save(GameSaveDto saveData) async {
    final rawJson = await _jsonCodec.encode(saveData.toJson());
    return _store.setString(saveKey, rawJson);
  }

  Future<GameSaveDto?> load() async {
    final rawJson = await _store.getString(saveKey);
    if (rawJson == null) {
      return null;
    }

    final decoded = await _jsonCodec.decode(rawJson);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('저장 데이터의 최상위 값은 객체여야 합니다.');
    }
    return GameSaveDto.fromJson(decoded);
  }

  Future<void> clear() => _store.remove(saveKey);
}
