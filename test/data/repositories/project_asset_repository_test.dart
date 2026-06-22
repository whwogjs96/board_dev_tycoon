import 'package:board_dev_tycoon/data/repositories/project_repository.dart';
import 'package:board_dev_tycoon/data/services/json_asset_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('번들된 projects.json에서 전체 프로젝트를 로딩한다', () async {
    final repository = AssetProjectRepository(JsonAssetService());

    final projects = await repository.getProjects();
    final outsourceProjects = await repository.getOutsourceProjects();
    final productProjects = await repository.getProductProjects();

    expect(projects, hasLength(12));
    expect(outsourceProjects, hasLength(6));
    expect(productProjects, hasLength(6));
    expect(await repository.getProjectById('landing_page'), isNotNull);
  });
}
