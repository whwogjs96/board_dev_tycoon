import '../../domain/entities/game_settlement.dart';
import '../../domain/repositories/game_persistence_repository.dart';
import '../datasources/local/game_state_local_data_source.dart';

class GamePersistenceRepositoryImpl implements GamePersistenceRepository {
  GamePersistenceRepositoryImpl(this._localDataSource);

  final GameStateLocalDataSource _localDataSource;

  @override
  Future<GameSettlement?> fetchLastSettlement() async {
    final stored = await _localDataSource.loadLastSettlement();
    if (stored == null) {
      return null;
    }
    return GameSettlement(
      timestampUtc: DateTime.fromMillisecondsSinceEpoch(
        stored.timestampMillis,
        isUtc: true,
      ),
      moneyChange: stored.moneyChange,
      codeChange: stored.codeChange,
    );
  }

  @override
  Future<void> saveSettlement(GameSettlement settlement) {
    return _localDataSource.saveLastSettlement(
      timestampMillis: settlement.timestampUtc.millisecondsSinceEpoch,
      moneyChange: settlement.moneyChange,
      codeChange: settlement.codeChange,
    );
  }
}
