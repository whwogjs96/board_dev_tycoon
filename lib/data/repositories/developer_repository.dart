import '../../domain/models/developer.dart';
import '../../domain/repositories/developer_repository.dart';
import '../models/developer_dto.dart';
import '../services/json_asset_service.dart';

final class AssetDeveloperRepository implements DeveloperRepository {
  AssetDeveloperRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/developers.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<Developer>? _cachedDevelopers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    final cached = _cachedDevelopers;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final json = await _jsonAssetService.loadObject(assetPath);
    final catalog = DeveloperCatalogDto.fromJson(json);
    final developers = catalog.developers
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(developers);
    return _cachedDevelopers = List.unmodifiable(developers);
  }

  @override
  Future<Developer?> getDeveloperById(String id) async {
    final developers = await getDevelopers();
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }

  void _validateUniqueIds(List<Developer> developers) {
    final ids = <String>{};
    for (final developer in developers) {
      if (!ids.add(developer.id)) {
        throw FormatException('중복된 개발자 ID가 있습니다: ${developer.id}');
      }
    }
  }
}
