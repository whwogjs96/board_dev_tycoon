import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/data/services/local_save_service.dart';
import 'package:board_dev_tycoon/data/services/string_key_value_store.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalSaveService', () {
    test('저장 데이터를 문자열 저장소에 저장하고 불러온다', () async {
      final store = _FakeStringKeyValueStore();
      final service = LocalSaveService(store);
      final saveData = GameSaveDto.fromDomain(
        GameSessionState(
          money: 300,
          outsourceCompletionCounts: const {'landing_page': 1},
        ),
        savedAt: DateTime.utc(2026, 6, 23),
      );

      await service.save(saveData);
      final loaded = await service.load();

      expect(store.values, contains(LocalSaveService.saveKey));
      expect(loaded, isNotNull);
      expect(loaded!.money, 300);
      expect(loaded.outsourceCompletionCounts['landing_page'], 1);
    });

    test('저장 데이터가 없으면 null을 반환한다', () async {
      final service = LocalSaveService(_FakeStringKeyValueStore());

      expect(await service.load(), isNull);
    });

    test('저장 데이터를 삭제한다', () async {
      final store = _FakeStringKeyValueStore();
      final service = LocalSaveService(store);
      final saveData = GameSaveDto.fromDomain(
        GameSessionState(),
        savedAt: DateTime.utc(2026, 6, 23),
      );

      await service.save(saveData);
      await service.clear();

      expect(await service.load(), isNull);
    });

    test('손상된 JSON이면 FormatException을 전달한다', () async {
      final store = _FakeStringKeyValueStore()
        ..values[LocalSaveService.saveKey] = '[invalid json';
      final service = LocalSaveService(store);

      expect(service.load(), throwsFormatException);
    });
  });
}

final class _FakeStringKeyValueStore implements StringKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}
