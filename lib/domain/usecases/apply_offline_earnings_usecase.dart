import 'dart:math';

import '../../core/time/time_provider.dart';
import '../entities/game_settlement.dart';
import '../entities/offline_earnings.dart';
import '../repositories/game_persistence_repository.dart';

class ApplyOfflineEarningsUseCase {
  ApplyOfflineEarningsUseCase(this._repository, this._timeProvider);

  final GamePersistenceRepository _repository;
  final TimeProvider _timeProvider;

  static const Duration _maxOfflineDuration = Duration(hours: 24);

  Future<OfflineEarnings> execute() async {
    final GameSettlement? lastSettlement = await _repository
        .fetchLastSettlement();
    if (lastSettlement == null) {
      return const OfflineEarnings(
        baseMoney: 0,
        baseCode: 0,
        moneyDelta: 0,
        codeDelta: 0,
        appliedDuration: Duration.zero,
      );
    }

    final int startMoney = lastSettlement.currentMoney;
    final int startCode = lastSettlement.currentCode;

    final DateTime nowUtc = await Future.value(_timeProvider.nowUtc());
    Duration elapsed = nowUtc.difference(lastSettlement.timestampUtc);

    if (elapsed.isNegative) {
      return OfflineEarnings(
        baseMoney: startMoney,
        baseCode: startCode,
        moneyDelta: 0,
        codeDelta: 0,
        appliedDuration: Duration.zero,
      );
    }

    if (elapsed < const Duration(minutes: 1)) {
      return OfflineEarnings(
        baseMoney: startMoney,
        baseCode: startCode,
        moneyDelta: 0,
        codeDelta: 0,
        appliedDuration: Duration.zero,
      );
    }

    if (elapsed > _maxOfflineDuration) {
      elapsed = _maxOfflineDuration;
    }

    final int elapsedSeconds = elapsed.inSeconds;
    int effectiveSeconds = elapsedSeconds;

    if (lastSettlement.moneyChange < 0) {
      final int secondsUntilZeroMoney = _secondsUntilDepleted(
        startValue: startMoney,
        negativeRatePerSecond: lastSettlement.moneyChange,
      );
      effectiveSeconds = effectiveSeconds < secondsUntilZeroMoney
          ? effectiveSeconds
          : secondsUntilZeroMoney;
    }

    if (lastSettlement.codeChange < 0) {
      final int secondsUntilZeroCode = _secondsUntilDepleted(
        startValue: startCode,
        negativeRatePerSecond: lastSettlement.codeChange,
      );
      effectiveSeconds = effectiveSeconds < secondsUntilZeroCode
          ? effectiveSeconds
          : secondsUntilZeroCode;
    }

    if (effectiveSeconds <= 0) {
      return OfflineEarnings(
        baseMoney: startMoney,
        baseCode: startCode,
        moneyDelta: 0,
        codeDelta: 0,
        appliedDuration: Duration.zero,
      );
    }

    int moneyReward = lastSettlement.moneyChange * effectiveSeconds;
    if (lastSettlement.moneyChange < 0) {
      moneyReward = max(moneyReward, -startMoney);
    }

    int codeReward = lastSettlement.codeChange * effectiveSeconds;
    if (lastSettlement.codeChange < 0) {
      codeReward = max(codeReward, -startCode);
    }

    return OfflineEarnings(
      baseMoney: startMoney,
      baseCode: startCode,
      moneyDelta: moneyReward,
      codeDelta: codeReward,
      appliedDuration: Duration(seconds: effectiveSeconds),
    );
  }

  int _secondsUntilDepleted({
    required int startValue,
    required int negativeRatePerSecond,
  }) {
    if (negativeRatePerSecond >= 0) {
      return 1 << 30; // effectively no cap
    }
    if (startValue <= 0) {
      return 0;
    }
    final int rateMagnitude = -negativeRatePerSecond;
    // 올림 나눗셈: startValue / rateMagnitude (소수점 올림)
    return (startValue + rateMagnitude - 1) ~/ rateMagnitude;
  }
}
