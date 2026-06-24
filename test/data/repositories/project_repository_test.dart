import 'package:board_dev_tycoon/data/repositories/project_repository.dart';
import 'package:board_dev_tycoon/data/services/json_asset_service.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssetProjectRepository', () {
    test('JSON을 한 번 로딩하고 결과를 캐시한다', () async {
      final service = _FakeJsonAssetService(_sampleProjects);
      final repository = AssetProjectRepository(service);

      final first = await repository.getProjects();
      final second = await repository.getProjects();

      expect(first, same(second));
      expect(first, hasLength(2));
      expect(service.loadCount, 1);
    });

    test('ID 및 프로젝트 종류로 조회한다', () async {
      final repository = AssetProjectRepository(
        _FakeJsonAssetService(_sampleProjects),
      );

      final project = await repository.getProjectById('landing_page');
      final missing = await repository.getProjectById('missing');
      final outsourceProjects = await repository.getOutsourceProjects();
      final productProjects = await repository.getProductProjects();

      expect(project, isA<OutsourceProject>());
      expect(missing, isNull);
      expect(outsourceProjects, hasLength(1));
      expect(productProjects, hasLength(1));
    });

    test('강제 새로고침이면 JSON을 다시 로딩한다', () async {
      final service = _FakeJsonAssetService(_sampleProjects);
      final repository = AssetProjectRepository(service);

      await repository.getProjects();
      await repository.getProjects(forceRefresh: true);

      expect(service.loadCount, 2);
    });

    test('중복 ID가 있으면 FormatException을 던진다', () async {
      final duplicateProjects = [_sampleProjects.first, _sampleProjects.first];
      final repository = AssetProjectRepository(
        _FakeJsonAssetService(duplicateProjects),
      );

      expect(repository.getProjects(), throwsFormatException);
    });
  });
}

final _sampleProjects = <Map<String, Object?>>[
  {
    'id': 'landing_page',
    'type': 'outsource',
    'name': '랜딩 페이지 제작',
    'description': '첫 외주',
    'grade': 'd',
    'difficulty': 'beginner',
    'requiredCode': 100,
    'rewardMoney': 300,
    'requiredParts': <String, Object?>{},
  },
  {
    'id': 'calculator_app',
    'type': 'product',
    'name': '광고 붙은 계산기 앱',
    'description': '첫 개발 프로젝트',
    'grade': 'd',
    'requiredCode': 300,
    'incomePerSecond': 4,
    'maintenanceCodePerSecond': 5,
    'requiredParts': {'android': 1},
  },
];

final class _FakeJsonAssetService implements JsonAssetService {
  _FakeJsonAssetService(this._data);

  final List<Map<String, Object?>> _data;
  int loadCount = 0;

  @override
  Future<Map<String, Object?>> loadObject(String assetPath) {
    throw UnimplementedError();
  }

  @override
  Future<List<Map<String, Object?>>> loadObjectList(String assetPath) async {
    loadCount += 1;
    return _data;
  }
}
