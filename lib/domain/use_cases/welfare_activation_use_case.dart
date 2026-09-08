import '../models/welfare_item.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';

enum ActivateWelfareStatus { activated, notFound, notOwned, alreadyActive }

class ActivateWelfareResult {
  const ActivateWelfareResult(this.status, {this.item});

  final ActivateWelfareStatus status;
  final WelfareItem? item;

  bool get isActivated => status == ActivateWelfareStatus.activated;
}

class ActivateWelfareUseCase {
  const ActivateWelfareUseCase(
    this._welfareRepository,
    this._gameSessionRepository,
  );

  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<ActivateWelfareResult> execute(
    String welfareItemId,
  ) => _gameSessionRepository.transact((session) async {
    final item = await _welfareRepository.getWelfareItemById(welfareItemId);
    if (item == null) {
      return const ActivateWelfareResult(ActivateWelfareStatus.notFound);
    }

    final state = session.currentState;
    if (!state.ownedWelfareItemIds.contains(item.id)) {
      return ActivateWelfareResult(ActivateWelfareStatus.notOwned, item: item);
    }
    if (state.activeWelfareItemIds.contains(item.id)) {
      return ActivateWelfareResult(
        ActivateWelfareStatus.alreadyActive,
        item: item,
      );
    }

    final activeWelfareItemIds = {...state.activeWelfareItemIds, item.id};
    final welfareScore = await _calculateWelfareScore(
      _welfareRepository,
      activeWelfareItemIds,
    );
    session.save(
      state.copyWith(
        activeWelfareItemIds: activeWelfareItemIds,
        welfareScore: welfareScore,
      ),
    );
    return ActivateWelfareResult(ActivateWelfareStatus.activated, item: item);
  });
}

enum DeactivateWelfareStatus { deactivated, notFound, notActive }

class DeactivateWelfareResult {
  const DeactivateWelfareResult(this.status, {this.item});

  final DeactivateWelfareStatus status;
  final WelfareItem? item;

  bool get isDeactivated => status == DeactivateWelfareStatus.deactivated;
}

class DeactivateWelfareUseCase {
  const DeactivateWelfareUseCase(
    this._welfareRepository,
    this._gameSessionRepository,
  );

  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<DeactivateWelfareResult> execute(String welfareItemId) =>
      _gameSessionRepository.transact((session) async {
        final item = await _welfareRepository.getWelfareItemById(welfareItemId);
        if (item == null) {
          return const DeactivateWelfareResult(
            DeactivateWelfareStatus.notFound,
          );
        }

        final state = session.currentState;
        if (!state.activeWelfareItemIds.contains(item.id)) {
          return DeactivateWelfareResult(
            DeactivateWelfareStatus.notActive,
            item: item,
          );
        }

        final activeWelfareItemIds = {...state.activeWelfareItemIds}
          ..remove(item.id);
        final welfareScore = await _calculateWelfareScore(
          _welfareRepository,
          activeWelfareItemIds,
        );
        session.save(
          state.copyWith(
            activeWelfareItemIds: activeWelfareItemIds,
            welfareScore: welfareScore,
          ),
        );
        return DeactivateWelfareResult(
          DeactivateWelfareStatus.deactivated,
          item: item,
        );
      });
}

Future<int> _calculateWelfareScore(
  WelfareRepository welfareRepository,
  Set<String> activeWelfareItemIds,
) async {
  if (activeWelfareItemIds.isEmpty) {
    return 0;
  }

  final items = await welfareRepository.getWelfareItems();
  var total = 0;
  for (final item in items) {
    if (activeWelfareItemIds.contains(item.id)) {
      total += item.welfareScore;
    }
  }
  return total;
}
