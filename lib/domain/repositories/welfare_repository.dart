import '../models/welfare_item.dart';

abstract interface class WelfareRepository {
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false});
  Future<WelfareItem?> getWelfareItemById(String id);
}
