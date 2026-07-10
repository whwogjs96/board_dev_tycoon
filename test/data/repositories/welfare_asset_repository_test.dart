import 'package:board_dev_tycoon/data/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/data/services/json_asset_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('번들된 welfare_items.json에서 전체 복지를 로딩한다', () async {
    final repository = AssetWelfareRepository(JsonAssetService());

    final items = await repository.getWelfareItems();
    final coffeeMachine = await repository.getWelfareItemById('coffee_machine');

    expect(items, hasLength(7));
    expect(coffeeMachine, isNotNull);
    expect(items.every((item) => item.upkeepCostPerSecond > 0), isTrue);
  });
}
