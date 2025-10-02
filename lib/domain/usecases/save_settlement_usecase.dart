import '../entities/game_settlement.dart';
import '../repositories/game_persistence_repository.dart';
import '../../core/time/time_provider.dart';

class SaveSettlementUseCase {
  SaveSettlementUseCase(this._repository, this._timeProvider);

  final GamePersistenceRepository _repository;
  final TimeProvider _timeProvider;

  Future<void> execute({
    required int moneyChange,
    required int codeChange,
    required int currentMoney,
    required int currentCode,
  }) async {
    final DateTime nowUtc = await Future.value(_timeProvider.nowUtc());
    final settlement = GameSettlement(
      timestampUtc: nowUtc,
      moneyChange: moneyChange,
      codeChange: codeChange,
      currentMoney: currentMoney,
      currentCode: currentCode,
    );
    await _repository.saveSettlement(settlement);
  }
}
