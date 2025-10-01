import '../entities/game_settlement.dart';

abstract class GamePersistenceRepository {
  Future<GameSettlement?> fetchLastSettlement();
  Future<void> saveSettlement(GameSettlement settlement);
}
