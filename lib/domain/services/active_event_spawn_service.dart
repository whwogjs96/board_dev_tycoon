import 'dart:async';
import 'dart:math';

import '../models/active_event.dart';
import '../models/active_event_definition.dart';
import '../models/game_session_state.dart';
import '../repositories/active_event_repository.dart';
import '../repositories/game_session_repository.dart';

enum ActiveEventSpawnStatus { spawned, skipped, cleaned }

final class ActiveEventSpawnResult {
  const ActiveEventSpawnResult(this.status, {this.event});

  const ActiveEventSpawnResult.skipped()
    : status = ActiveEventSpawnStatus.skipped,
      event = null;

  final ActiveEventSpawnStatus status;
  final ActiveEventDefinition? event;
}

final class ActiveEventSpawnService {
  ActiveEventSpawnService(
    this._gameSessionRepository,
    this._activeEventRepository, {
    this.tickInterval = const Duration(seconds: 30),
    this.baseChancePercent = 4,
    this.activeChancePercent = 18,
    DateTime Function()? now,
    Random? random,
  }) : _now = now,
       _random = random ?? Random();

  final GameSessionRepository _gameSessionRepository;
  final ActiveEventRepository _activeEventRepository;
  final Duration tickInterval;
  final int baseChancePercent;
  final int activeChancePercent;
  final DateTime Function()? _now;
  final Random _random;

  Timer? _timer;
  bool _isTicking = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;

  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(tick());
    });
  }

  Future<ActiveEventSpawnResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const ActiveEventSpawnResult.skipped();
    }

    _isTicking = true;
    try {
      final chanceRoll = _random.nextInt(100);
      return await _gameSessionRepository.transact(
        (session) async {
          final now = (_now?.call() ?? DateTime.now()).toUtc();
          final state = session.currentState;
          final cleanedState = _cleanupExpired(state, now);
          if (!identical(cleanedState, state)) {
            session.save(cleanedState);
          }
          if (cleanedState.pendingActiveEvent != null) {
            return const ActiveEventSpawnResult.skipped();
          }

          final chancePercent = cleanedState.activePlayStats.isActiveAt(now)
              ? activeChancePercent
              : baseChancePercent;
          if (chancePercent <= 0 || chanceRoll >= chancePercent) {
            return !identical(cleanedState, state)
                ? const ActiveEventSpawnResult(ActiveEventSpawnStatus.cleaned)
                : const ActiveEventSpawnResult.skipped();
          }

          final events = await _activeEventRepository.getActiveEvents();
          final eligible = events
              .where((event) => _isEligible(event, cleanedState, now))
              .toList(growable: false);
          if (eligible.isEmpty) {
            return const ActiveEventSpawnResult.skipped();
          }

          final definition = _pickWeighted(eligible);
          final pendingEvent = PendingActiveEvent(
            definitionId: definition.id,
            createdAt: now,
            expiresAt: now.add(definition.acceptLimit),
          );
          session.save(cleanedState.copyWith(pendingActiveEvent: pendingEvent));
          return ActiveEventSpawnResult(
            ActiveEventSpawnStatus.spawned,
            event: definition,
          );
        },
        isCancelled: () => _isDisposed,
        onCancelled: () => const ActiveEventSpawnResult.skipped(),
      );
    } finally {
      _isTicking = false;
    }
  }

  GameSessionState _cleanupExpired(GameSessionState state, DateTime now) {
    final pending = state.pendingActiveEvent;
    final nextPending = pending != null && pending.isExpiredAt(now)
        ? null
        : pending;
    final nextActiveEvents = Map<String, ActiveEvent>.of(state.activeEvents)
      ..removeWhere((_, event) => event.isExpiredAt(now));

    if (identical(nextPending, pending) &&
        nextActiveEvents.length == state.activeEvents.length) {
      return state;
    }
    return state.copyWith(
      pendingActiveEvent: nextPending,
      activeEvents: nextActiveEvents,
    );
  }

  bool _isEligible(
    ActiveEventDefinition definition,
    GameSessionState state,
    DateTime now,
  ) {
    if (state.activeEvents.containsKey(definition.id)) {
      return false;
    }

    return switch (definition.trigger) {
      ActiveEventTrigger.always => true,
      ActiveEventTrigger.recentClicks => state.activePlayStats.isActiveAt(now),
      ActiveEventTrigger.projectInProgress => state.activeProjectId != null,
    };
  }

  ActiveEventDefinition _pickWeighted(List<ActiveEventDefinition> events) {
    final totalWeight = events.fold<int>(0, (sum, event) => sum + event.weight);
    var cursor = _random.nextInt(totalWeight);
    for (final event in events) {
      cursor -= event.weight;
      if (cursor < 0) {
        return event;
      }
    }
    return events.last;
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
