import '../entities/game_settlement.dart';
import '../entities/offline_earnings.dart';
import '../repositories/game_persistence_repository.dart';
import '../../core/time/time_provider.dart';

class ApplyOfflineEarningsUseCase {
  ApplyOfflineEarningsUseCase(this._repository, this._timeProvider);

  final GamePersistenceRepository _repository;
  final TimeProvider _timeProvider;

  static const Duration _maxOfflineDuration = Duration(hours: 24);

  Future<OfflineEarnings> execute() async {
    final GameSettlement? lastSettlement = await _repository
        .fetchLastSettlement();
    if (lastSettlement == null) {
      return OfflineEarnings.zero();
    }

    final DateTime nowUtc = await Future.value(_timeProvider.nowUtc());
    Duration elapsed = nowUtc.difference(lastSettlement.timestampUtc);

    if (elapsed.isNegative || elapsed.inSeconds == 0) {
      return OfflineEarnings.zero();
    }

    if (elapsed > _maxOfflineDuration) {
      elapsed = _maxOfflineDuration;
    }

    final int elapsedSeconds = elapsed.inSeconds;

    final int moneyReward = lastSettlement.moneyChange * elapsedSeconds;
    final int codeReward = lastSettlement.codeChange * elapsedSeconds;

    return OfflineEarnings(
      moneyDelta: moneyReward,
      codeDelta: codeReward,
      appliedDuration: elapsed,
    );
  }
}
