import '../../domain/models/developer_trait.dart';
import '../../domain/repositories/developer_trait_repository.dart';
import '../models/developer_trait_dto.dart';
import '../services/json_asset_service.dart';

final class AssetDeveloperTraitRepository implements DeveloperTraitRepository {
  AssetDeveloperTraitRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/traits.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<DeveloperTrait>? _cachedTraits;

  @override
  Future<List<DeveloperTrait>> getTraits({bool forceRefresh = false}) async {
    final cached = _cachedTraits;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final json = await _jsonAssetService.loadObject(assetPath);
    final catalog = DeveloperTraitCatalogDto.fromJson(json);
    final traits = catalog.traits
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(traits);
    return _cachedTraits = List.unmodifiable(traits);
  }

  @override
  Future<DeveloperTrait?> getTraitById(String id) async {
    final traits = await getTraits();
    for (final trait in traits) {
      if (trait.id == id) {
        return trait;
      }
    }
    return null;
  }

  void _validateUniqueIds(List<DeveloperTrait> traits) {
    final ids = <String>{};
    for (final trait in traits) {
      if (!ids.add(trait.id)) {
        throw FormatException('중복된 개발자 특성 ID가 있습니다: ${trait.id}');
      }
    }
  }
}
