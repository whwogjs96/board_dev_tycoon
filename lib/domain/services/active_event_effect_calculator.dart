import '../models/active_event_effect.dart';
import '../repositories/active_event_repository.dart';
import '../repositories/game_session_repository.dart';

abstract interface class ActiveEventEffectCalculator {
  Future<int> totalPercent(ActiveEventEffectType type);
}

final class RuntimeActiveEventEffectCalculator
    implements ActiveEventEffectCalculator {
  const RuntimeActiveEventEffectCalculator(
    this._gameSessionRepository,
    this._activeEventRepository, {
    DateTime Function()? now,
  }) : _now = now;

  final GameSessionRepository _gameSessionRepository;
  final ActiveEventRepository _activeEventRepository;
  final DateTime Function()? _now;

  @override
  Future<int> totalPercent(ActiveEventEffectType type) async {
    final state = _gameSessionRepository.currentState;
    if (state.activeEvents.isEmpty) {
      return 0;
    }

    final now = (_now?.call() ?? DateTime.now()).toUtc();
    var total = 0;
    for (final event in state.activeEvents.values) {
      if (event.isExpiredAt(now)) {
        continue;
      }
      final definition = await _activeEventRepository.getActiveEventById(
        event.definitionId,
      );
      if (definition == null) {
        continue;
      }
      for (final effect in definition.effects) {
        if (effect.type == type) {
          total += effect.value;
        }
      }
    }
    return total;
  }
}

final class NoActiveEventEffectCalculator
    implements ActiveEventEffectCalculator {
  const NoActiveEventEffectCalculator();

  @override
  Future<int> totalPercent(ActiveEventEffectType type) async => 0;
}
