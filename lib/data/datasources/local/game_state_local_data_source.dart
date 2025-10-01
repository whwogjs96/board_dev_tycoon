import 'package:shared_preferences/shared_preferences.dart';

class GameStateLocalDataSource {
  static const String lastSettlementKey = 'last_settlement_time';
  static const String lastMoneyChangeKey = 'last_money_change';
  static const String lastCodeChangeKey = 'last_code_change';

  Future<StoredSettlement?> loadLastSettlement() async {
    final prefs = await SharedPreferences.getInstance();
    final int? timestamp = prefs.getInt(lastSettlementKey);
    if (timestamp == null) {
      return null;
    }
    final int moneyChange = prefs.getInt(lastMoneyChangeKey) ?? 0;
    final int codeChange = prefs.getInt(lastCodeChangeKey) ?? 0;
    return StoredSettlement(
      timestampMillis: timestamp,
      moneyChange: moneyChange,
      codeChange: codeChange,
    );
  }

  Future<void> saveLastSettlement({
    required int timestampMillis,
    required int moneyChange,
    required int codeChange,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(lastSettlementKey, timestampMillis);
    await prefs.setInt(lastMoneyChangeKey, moneyChange);
    await prefs.setInt(lastCodeChangeKey, codeChange);
  }
}

/// SharedPreferences에 저장된 정산 스냅샷을 전달하기 위한 내부 DTO.
class StoredSettlement {
  final int timestampMillis;
  final int moneyChange;
  final int codeChange;

  const StoredSettlement({
    required this.timestampMillis,
    required this.moneyChange,
    required this.codeChange,
  });
}
