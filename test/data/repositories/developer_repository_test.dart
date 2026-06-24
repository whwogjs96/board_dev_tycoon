import 'package:board_dev_tycoon/data/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/data/services/json_asset_service.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssetDeveloperRepository', () {
    test('JSON을 한 번 로딩하고 결과를 캐시한다', () async {
      final service = _FakeJsonAssetService(_catalogJson());
      final repository = AssetDeveloperRepository(service);

      final first = await repository.getDevelopers();
      final second = await repository.getDevelopers();

      expect(first, same(second));
      expect(first, hasLength(2));
      expect(service.loadCount, 1);
    });

    test('ID로 개발자를 조회하고 없으면 null을 반환한다', () async {
      final repository = AssetDeveloperRepository(
        _FakeJsonAssetService(_catalogJson()),
      );

      final developer = await repository.getDeveloperById('kim_minjun');
      final missing = await repository.getDeveloperById('missing');

      expect(developer?.name, '김민준');
      expect(developer?.grade, DeveloperGrade.d);
      expect(missing, isNull);
    });

    test('강제 새로고침이면 JSON을 다시 로딩한다', () async {
      final service = _FakeJsonAssetService(_catalogJson());
      final repository = AssetDeveloperRepository(service);

      await repository.getDevelopers();
      await repository.getDevelopers(forceRefresh: true);

      expect(service.loadCount, 2);
    });

    test('중복 ID가 있으면 FormatException을 던진다', () {
      final developer = _developerJson(id: 'duplicate', name: '김민준');
      final repository = AssetDeveloperRepository(
        _FakeJsonAssetService({
          'schemaVersion': 1,
          'developers': [developer, developer],
        }),
      );

      expect(repository.getDevelopers(), throwsFormatException);
    });
  });
}

Map<String, Object?> _catalogJson() {
  return {
    'schemaVersion': 1,
    'developers': [
      _developerJson(id: 'kim_minjun', name: '김민준'),
      _developerJson(id: 'lee_seoyeon', name: '이서연'),
    ],
  };
}

Map<String, Object?> _developerJson({
  required String id,
  required String name,
}) {
  return {
    'id': id,
    'name': name,
    'grade': 'd',
    'parts': ['web'],
    'codePerSecond': 4,
    'salary': 100,
    'stress': 0,
    'hireCost': 300,
    'traitIds': ['low_salary'],
  };
}

final class _FakeJsonAssetService implements JsonAssetService {
  _FakeJsonAssetService(this.data);

  final Map<String, Object?> data;
  int loadCount = 0;

  @override
  Future<Map<String, Object?>> loadObject(String assetPath) async {
    loadCount += 1;
    return data;
  }

  @override
  Future<List<Map<String, Object?>>> loadObjectList(String assetPath) {
    throw UnimplementedError();
  }
}
