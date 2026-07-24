import '../models/equipment_item.dart';

abstract interface class EquipmentRepository {
  Future<List<EquipmentItem>> getEquipmentItems({bool forceRefresh = false});

  Future<EquipmentItem?> getEquipmentItemById(String id);
}
