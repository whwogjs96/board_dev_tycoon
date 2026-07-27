import '../models/welfare_item.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';
import '../services/unlock_condition_evaluator.dart';

enum PurchaseWelfareStatus {
  purchased,
  notFound,
  alreadyOwned,
  locked,
  notEnoughMoney,
}

class PurchaseWelfareResult {
  const PurchaseWelfareResult(
    this.status, {
    this.item,
    this.unmetConditionLabels = const [],
  });

  final PurchaseWelfareStatus status;
  final WelfareItem? item;
  final List<String> unmetConditionLabels;

  bool get isPurchased => status == PurchaseWelfareStatus.purchased;
}

class PurchaseWelfareUseCase {
  const PurchaseWelfareUseCase(
    this._welfareRepository,
    this._gameSessionRepository,
    this._unlockConditionEvaluator,
  );

  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;
  final UnlockConditionEvaluator _unlockConditionEvaluator;

  Future<PurchaseWelfareResult> execute(String welfareItemId) async {
    final item = await _welfareRepository.getWelfareItemById(welfareItemId);
    if (item == null) {
      return const PurchaseWelfareResult(PurchaseWelfareStatus.notFound);
    }

    return executeItem(item);
  }

  Future<PurchaseWelfareResult> executeItem(WelfareItem item) async {
    final state = _gameSessionRepository.currentState;
    if (state.ownedWelfareItemIds.contains(item.id)) {
      return PurchaseWelfareResult(
        PurchaseWelfareStatus.alreadyOwned,
        item: item,
      );
    }
    final unlockResult = await _unlockConditionEvaluator.evaluate(
      item.unlockConditionIds,
      state,
    );
    if (!unlockResult.isUnlocked) {
      return PurchaseWelfareResult(
        PurchaseWelfareStatus.locked,
        item: item,
        unmetConditionLabels: unlockResult.unmetConditionLabels,
      );
    }
    if (state.money < item.purchaseCost) {
      return PurchaseWelfareResult(
        PurchaseWelfareStatus.notEnoughMoney,
        item: item,
      );
    }

    _gameSessionRepository.save(
      state.copyWith(
        money: state.money - item.purchaseCost,
        ownedWelfareItemIds: {...state.ownedWelfareItemIds, item.id},
      ),
    );
    return PurchaseWelfareResult(PurchaseWelfareStatus.purchased, item: item);
  }
}
