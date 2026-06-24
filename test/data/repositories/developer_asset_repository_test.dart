import 'package:board_dev_tycoon/data/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/data/services/json_asset_service.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('번들된 developers.json에서 전체 개발자를 로딩한다', () async {
    final repository = AssetDeveloperRepository(JsonAssetService());

    final developers = await repository.getDevelopers();
    final crossPlatform = await repository.getDeveloperById('na_yerin');

    expect(developers, hasLength(17));
    expect(crossPlatform?.name, '나예린');
    expect(crossPlatform?.parts, {DeveloperPart.android, DeveloperPart.ios});
  });
}
