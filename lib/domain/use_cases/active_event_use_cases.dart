import '../models/active_event.dart';
import '../models/active_event_definition.dart';
import '../repositories/active_event_repository.dart';
import '../repositories/game_session_repository.dart';

enum AcceptActiveEventStatus { accepted, noPendingEvent, expired, notFound }

final class AcceptActiveEventResult {
  const AcceptActiveEventResult(this.status, {this.event});

  final AcceptActiveEventStatus status;
  final ActiveEventDefinition? event;

  bool get isAccepted => status == AcceptActiveEventStatus.accepted;
}

final class AcceptActiveEventUseCase {
  const AcceptActiveEventUseCase(
    this._gameSessionRepository,
    this._activeEventRepository, {
    DateTime Function()? now,
  }) : _now = now;

  final GameSessionRepository _gameSessionRepository;
  final ActiveEventRepository _activeEventRepository;
  final DateTime Function()? _now;

  Future<AcceptActiveEventResult> execute() async {
    final state = _gameSessionRepository.currentState;
    final pending = state.pendingActiveEvent;
    if (pending == null) {
      return const AcceptActiveEventResult(
        AcceptActiveEventStatus.noPendingEvent,
      );
    }

    final now = (_now?.call() ?? DateTime.now()).toUtc();
    if (pending.isExpiredAt(now)) {
      _gameSessionRepository.save(state.copyWith(pendingActiveEvent: null));
      return const AcceptActiveEventResult(AcceptActiveEventStatus.expired);
    }

    final definition = await _activeEventRepository.getActiveEventById(
      pending.definitionId,
    );
    if (definition == null) {
      _gameSessionRepository.save(state.copyWith(pendingActiveEvent: null));
      return const AcceptActiveEventResult(AcceptActiveEventStatus.notFound);
    }

    final activeEvents = Map<String, ActiveEvent>.of(state.activeEvents)
      ..[definition.id] = ActiveEvent(
        definitionId: definition.id,
        startedAt: now,
        endsAt: now.add(definition.duration),
      );
    _gameSessionRepository.save(
      state.copyWith(pendingActiveEvent: null, activeEvents: activeEvents),
    );
    return AcceptActiveEventResult(
      AcceptActiveEventStatus.accepted,
      event: definition,
    );
  }
}

final class DismissActiveEventUseCase {
  const DismissActiveEventUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  void execute() {
    final state = _gameSessionRepository.currentState;
    if (state.pendingActiveEvent == null) {
      return;
    }
    _gameSessionRepository.save(state.copyWith(pendingActiveEvent: null));
  }
}

final class RecordActivePlayUseCase {
  const RecordActivePlayUseCase(
    this._gameSessionRepository, {
    DateTime Function()? now,
  }) : _now = now;

  final GameSessionRepository _gameSessionRepository;
  final DateTime Function()? _now;

  void recordClick() {
    final state = _gameSessionRepository.currentState;
    final now = (_now?.call() ?? DateTime.now()).toUtc();
    _gameSessionRepository.save(
      state.copyWith(activePlayStats: state.activePlayStats.recordClick(now)),
    );
  }
}
