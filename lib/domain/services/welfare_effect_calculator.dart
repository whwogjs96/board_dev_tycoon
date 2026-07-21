import '../models/game_session_state.dart';
import '../models/welfare_effect.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';

abstract interface class WelfareEffectCalculator {
  Future<int> totalPercent(WelfareEffectType type);
}

final class ActiveWelfareEffectCalculator implements WelfareEffectCalculator {
  const ActiveWelfareEffectCalculator(
    this._gameSessionRepository,
    this._welfareRepository,
  );

  final GameSessionRepository _gameSessionRepository;
  final WelfareRepository _welfareRepository;

  @override
  Future<int> totalPercent(WelfareEffectType type) async {
    final state = _gameSessionRepository.currentState;
    return totalPercentForState(type, state);
  }

  Future<int> totalPercentForState(
    WelfareEffectType type,
    GameSessionState state,
  ) async {
    if (state.activeWelfareItemIds.isEmpty) {
      return 0;
    }

    final items = await _welfareRepository.getWelfareItems();
    var total = 0;
    for (final item in items) {
      if (!state.activeWelfareItemIds.contains(item.id)) {
        continue;
      }
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value;
        }
      }
    }
    return total;
  }
}

final class NoWelfareEffectCalculator implements WelfareEffectCalculator {
  const NoWelfareEffectCalculator();

  @override
  Future<int> totalPercent(WelfareEffectType type) async => 0;
}

int applyPercentBonus(int base, int percent) {
  if (base <= 0 || percent <= 0) {
    return base;
  }
  return base * (100 + percent) ~/ 100;
}

int applyPercentReduction(int base, int percent) {
  if (base <= 0 || percent <= 0) {
    return base;
  }
  final clampedPercent = percent.clamp(0, 100);
  final remainingPercent = 100 - clampedPercent;
  return (base * remainingPercent + 99) ~/ 100;
}
