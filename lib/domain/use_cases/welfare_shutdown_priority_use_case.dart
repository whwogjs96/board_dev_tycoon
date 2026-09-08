import '../models/welfare_shutdown_priority.dart';
import '../repositories/game_session_repository.dart';

enum SetWelfareShutdownPriorityStatus { updated, notOwned }

class SetWelfareShutdownPriorityResult {
  const SetWelfareShutdownPriorityResult(this.status);

  final SetWelfareShutdownPriorityStatus status;

  bool get isUpdated => status == SetWelfareShutdownPriorityStatus.updated;
}

class SetWelfareShutdownPriorityUseCase {
  const SetWelfareShutdownPriorityUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  SetWelfareShutdownPriorityResult execute(
    String welfareItemId,
    WelfareShutdownPriority priority,
  ) => _gameSessionRepository.transactSync((session) {
    final state = session.currentState;
    if (!state.ownedWelfareItemIds.contains(welfareItemId)) {
      return const SetWelfareShutdownPriorityResult(
        SetWelfareShutdownPriorityStatus.notOwned,
      );
    }

    final priorities = Map<String, WelfareShutdownPriority>.of(
      state.welfareShutdownPriorities,
    );
    if (priority == WelfareShutdownPriority.normal) {
      priorities.remove(welfareItemId);
    } else {
      priorities[welfareItemId] = priority;
    }

    session.save(state.copyWith(welfareShutdownPriorities: priorities));
    return const SetWelfareShutdownPriorityResult(
      SetWelfareShutdownPriorityStatus.updated,
    );
  });
}
