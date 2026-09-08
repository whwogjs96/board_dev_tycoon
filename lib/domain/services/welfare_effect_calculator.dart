import '../models/game_session_state.dart';
import '../models/welfare_effect.dart';
import '../repositories/equipment_repository.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';

abstract interface class WelfareEffectCalculator {
  Future<int> totalPercent(WelfareEffectType type);
}

extension WelfareEffectsForSnapshot on WelfareEffectCalculator {
  Future<int> percentFor(WelfareEffectType type, GameSessionState state) {
    final calculator = this;
    if (calculator is ActiveWelfareEffectCalculator) {
      return calculator.totalPercentForState(type, state);
    }
    return totalPercent(type);
  }
}

final class ActiveWelfareEffectCalculator implements WelfareEffectCalculator {
  const ActiveWelfareEffectCalculator(
    this._gameSessionRepository,
    this._welfareRepository,
    this._equipmentRepository,
  );

  final GameSessionRepository _gameSessionRepository;
  final WelfareRepository _welfareRepository;
  final EquipmentRepository _equipmentRepository;

  @override
  Future<int> totalPercent(WelfareEffectType type) async {
    final state = _gameSessionRepository.currentState;
    return totalPercentForState(type, state);
  }

  Future<int> totalPercentForState(
    WelfareEffectType type,
    GameSessionState state,
  ) async {
    if (state.activeWelfareItemIds.isEmpty &&
        state.activeEquipmentItemIds.isEmpty) {
      return 0;
    }

    var total = 0;
    total += await _activeWelfareEffectTotal(type, state);
    total += await _activeEquipmentEffectTotal(type, state);
    return total;
  }

  Future<int> _activeWelfareEffectTotal(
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

  Future<int> _activeEquipmentEffectTotal(
    WelfareEffectType type,
    GameSessionState state,
  ) async {
    if (state.activeEquipmentItemIds.isEmpty) {
      return 0;
    }
    final items = await _equipmentRepository.getEquipmentItems();
    var total = 0;
    for (final item in items) {
      if (!state.activeEquipmentItemIds.contains(item.id)) {
        continue;
      }
      final level = state.equipmentLevels[item.id] ?? 1;
      for (final effect in item.effects) {
        if (effect.type == type) {
          total += effect.value * level;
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
