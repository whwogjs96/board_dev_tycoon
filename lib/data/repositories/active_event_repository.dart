import '../../domain/models/active_event_definition.dart';
import '../../domain/repositories/active_event_repository.dart';
import '../models/active_event_dto.dart';
import '../services/json_asset_service.dart';

final class AssetActiveEventRepository implements ActiveEventRepository {
  AssetActiveEventRepository(
    this._jsonAssetService, {
    this.assetPath = 'assets/data/active_events.json',
  });

  final JsonAssetService _jsonAssetService;
  final String assetPath;

  List<ActiveEventDefinition>? _cachedEvents;

  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async {
    final cached = _cachedEvents;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final json = await _jsonAssetService.loadObject(assetPath);
    final catalog = ActiveEventCatalogDto.fromJson(json);
    final events = catalog.events
        .map((dto) => dto.toDomain())
        .toList(growable: false);

    _validateUniqueIds(events);
    return _cachedEvents = List.unmodifiable(events);
  }

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    final events = await getActiveEvents();
    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }
    return null;
  }

  void _validateUniqueIds(List<ActiveEventDefinition> events) {
    final ids = <String>{};
    for (final event in events) {
      if (!ids.add(event.id)) {
        throw FormatException('중복된 이벤트 ID가 있습니다: ${event.id}');
      }
    }
  }
}
