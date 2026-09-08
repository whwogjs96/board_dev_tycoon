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

  Future<AcceptActiveEventResult> execute() => _gameSessionRepository.transact((
    session,
  ) async {
    final state = session.currentState;
    final pending = state.pendingActiveEvent;
    if (pending == null) {
      return const AcceptActiveEventResult(
        AcceptActiveEventStatus.noPendingEvent,
      );
    }

    final now = (_now?.call() ?? DateTime.now()).toUtc();
    if (pending.isExpiredAt(now)) {
      session.save(state.copyWith(pendingActiveEvent: null));
      return const AcceptActiveEventResult(AcceptActiveEventStatus.expired);
    }

    final definition = await _activeEventRepository.getActiveEventById(
      pending.definitionId,
    );
    final acceptedAt = (_now?.call() ?? DateTime.now()).toUtc();
    if (pending.isExpiredAt(acceptedAt)) {
      session.save(state.copyWith(pendingActiveEvent: null));
      return const AcceptActiveEventResult(AcceptActiveEventStatus.expired);
    }
    if (definition == null) {
      session.save(state.copyWith(pendingActiveEvent: null));
      return const AcceptActiveEventResult(AcceptActiveEventStatus.notFound);
    }

    final activeEvents = Map<String, ActiveEvent>.of(state.activeEvents)
      ..[definition.id] = ActiveEvent(
        definitionId: definition.id,
        startedAt: acceptedAt,
        endsAt: acceptedAt.add(definition.duration),
      );
    session.save(
      state.copyWith(pendingActiveEvent: null, activeEvents: activeEvents),
    );
    return AcceptActiveEventResult(
      AcceptActiveEventStatus.accepted,
      event: definition,
    );
  });
}

final class DismissActiveEventUseCase {
  const DismissActiveEventUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  void execute() => _gameSessionRepository.transactSync((session) {
    final state = session.currentState;
    if (state.pendingActiveEvent == null) {
      return;
    }
    session.save(state.copyWith(pendingActiveEvent: null));
  });
}

final class RecordActivePlayUseCase {
  const RecordActivePlayUseCase(
    this._gameSessionRepository, {
    DateTime Function()? now,
  }) : _now = now;

  final GameSessionRepository _gameSessionRepository;
  final DateTime Function()? _now;

  void recordClick() => _gameSessionRepository.transactSync((session) {
    final state = session.currentState;
    final now = (_now?.call() ?? DateTime.now()).toUtc();
    session.save(
      state.copyWith(activePlayStats: state.activePlayStats.recordClick(now)),
    );
  });
}
