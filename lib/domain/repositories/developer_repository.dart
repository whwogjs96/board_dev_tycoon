import '../models/developer.dart';

abstract interface class DeveloperRepository {
  Future<List<Developer>> getDevelopers({bool forceRefresh = false});

  Future<Developer?> getDeveloperById(String id);
}
