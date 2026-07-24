import '../models/developer_trait.dart';

abstract interface class DeveloperTraitRepository {
  Future<List<DeveloperTrait>> getTraits({bool forceRefresh = false});
  Future<DeveloperTrait?> getTraitById(String id);
}
