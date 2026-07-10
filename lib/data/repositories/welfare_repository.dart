import '../../domain/models/welfare_item.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../models/welfare_item_dto.dart';
import '../services/json_asset_service.dart';

final class AssetWelfareRepository implements WelfareRepository {
  AssetWelfareRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/welfare_items.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<WelfareItem>? _cachedWelfareItems;

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    final cached = _cachedWelfareItems;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final json = await _jsonAssetService.loadObject(assetPath);
    final catalog = WelfareCatalogDto.fromJson(json);
    final items = catalog.items
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(items);
    return _cachedWelfareItems = List.unmodifiable(items);
  }

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    final items = await getWelfareItems();
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  void _validateUniqueIds(List<WelfareItem> items) {
    final ids = <String>{};
    for (final item in items) {
      if (!ids.add(item.id)) {
        throw FormatException('중복된 복지 ID가 있습니다: ${item.id}');
      }
    }
  }
}
