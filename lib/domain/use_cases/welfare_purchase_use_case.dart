import '../models/welfare_item.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';

enum PurchaseWelfareStatus { purchased, notFound, alreadyOwned, notEnoughMoney }

class PurchaseWelfareResult {
  const PurchaseWelfareResult(this.status, {this.item});

  final PurchaseWelfareStatus status;
  final WelfareItem? item;

  bool get isPurchased => status == PurchaseWelfareStatus.purchased;
}

class PurchaseWelfareUseCase {
  const PurchaseWelfareUseCase(
    this._welfareRepository,
    this._gameSessionRepository,
  );

  final WelfareRepository _welfareRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<PurchaseWelfareResult> execute(String welfareItemId) async {
    final item = await _welfareRepository.getWelfareItemById(welfareItemId);
    if (item == null) {
      return const PurchaseWelfareResult(PurchaseWelfareStatus.notFound);
    }

    return executeItem(item);
  }

  PurchaseWelfareResult executeItem(WelfareItem item) {
    final state = _gameSessionRepository.currentState;
    if (state.ownedWelfareItemIds.contains(item.id)) {
      return PurchaseWelfareResult(
        PurchaseWelfareStatus.alreadyOwned,
        item: item,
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
