import '../models/active_event_definition.dart';

abstract interface class ActiveEventRepository {
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  });

  Future<ActiveEventDefinition?> getActiveEventById(String id);
}
