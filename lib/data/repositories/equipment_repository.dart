import '../../domain/models/equipment_item.dart';
import '../../domain/repositories/equipment_repository.dart';
import '../models/equipment_item_dto.dart';
import '../services/json_asset_service.dart';

final class AssetEquipmentRepository implements EquipmentRepository {
  AssetEquipmentRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/equipment_items.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<EquipmentItem>? _cachedEquipmentItems;

  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async {
    final cached = _cachedEquipmentItems;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final json = await _jsonAssetService.loadObject(assetPath);
    final catalog = EquipmentCatalogDto.fromJson(json);
    final items = catalog.items
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(items);
    return _cachedEquipmentItems = List.unmodifiable(items);
  }

  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async {
    final items = await getEquipmentItems();
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  void _validateUniqueIds(List<EquipmentItem> items) {
    final ids = <String>{};
    for (final item in items) {
      if (!ids.add(item.id)) {
        throw FormatException('중복된 장비 ID가 있습니다: ${item.id}');
      }
    }
  }
}
