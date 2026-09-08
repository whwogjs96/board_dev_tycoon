import '../models/equipment_item.dart';
import '../repositories/equipment_repository.dart';
import '../repositories/game_session_repository.dart';
import '../services/unlock_condition_evaluator.dart';

enum PurchaseEquipmentStatus {
  purchased,
  notFound,
  alreadyOwned,
  locked,
  notEnoughMoney,
}

class PurchaseEquipmentResult {
  const PurchaseEquipmentResult(
    this.status, {
    this.item,
    this.unmetConditionLabels = const [],
  });

  final PurchaseEquipmentStatus status;
  final EquipmentItem? item;
  final List<String> unmetConditionLabels;

  bool get isPurchased => status == PurchaseEquipmentStatus.purchased;
}

class PurchaseEquipmentUseCase {
  const PurchaseEquipmentUseCase(
    this._equipmentRepository,
    this._gameSessionRepository,
    this._unlockConditionEvaluator,
  );

  final EquipmentRepository _equipmentRepository;
  final GameSessionRepository _gameSessionRepository;
  final UnlockConditionEvaluator _unlockConditionEvaluator;

  Future<PurchaseEquipmentResult> execute(String equipmentItemId) =>
      _gameSessionRepository.transact((session) async {
        final item = await _equipmentRepository.getEquipmentItemById(
          equipmentItemId,
        );
        if (item == null) {
          return const PurchaseEquipmentResult(
            PurchaseEquipmentStatus.notFound,
          );
        }

        final state = session.currentState;
        if (state.ownedEquipmentItemIds.contains(item.id)) {
          return PurchaseEquipmentResult(
            PurchaseEquipmentStatus.alreadyOwned,
            item: item,
          );
        }
        final unlockResult = await _unlockConditionEvaluator.evaluate(
          item.unlockConditionIds,
          state,
        );
        if (!unlockResult.isUnlocked) {
          return PurchaseEquipmentResult(
            PurchaseEquipmentStatus.locked,
            item: item,
            unmetConditionLabels: unlockResult.unmetConditionLabels,
          );
        }
        if (state.money < item.purchaseCost) {
          return PurchaseEquipmentResult(
            PurchaseEquipmentStatus.notEnoughMoney,
            item: item,
          );
        }

        session.save(
          state.copyWith(
            money: state.money - item.purchaseCost,
            ownedEquipmentItemIds: {...state.ownedEquipmentItemIds, item.id},
            equipmentLevels: {...state.equipmentLevels, item.id: 1},
          ),
        );
        return PurchaseEquipmentResult(
          PurchaseEquipmentStatus.purchased,
          item: item,
        );
      });
}

enum ActivateEquipmentStatus { activated, notFound, notOwned, alreadyActive }

class ActivateEquipmentResult {
  const ActivateEquipmentResult(this.status, {this.item});

  final ActivateEquipmentStatus status;
  final EquipmentItem? item;

  bool get isActivated => status == ActivateEquipmentStatus.activated;
}

class ActivateEquipmentUseCase {
  const ActivateEquipmentUseCase(
    this._equipmentRepository,
    this._gameSessionRepository,
  );

  final EquipmentRepository _equipmentRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<ActivateEquipmentResult> execute(String equipmentItemId) =>
      _gameSessionRepository.transact((session) async {
        final item = await _equipmentRepository.getEquipmentItemById(
          equipmentItemId,
        );
        if (item == null) {
          return const ActivateEquipmentResult(
            ActivateEquipmentStatus.notFound,
          );
        }

        final state = session.currentState;
        if (!state.ownedEquipmentItemIds.contains(item.id)) {
          return ActivateEquipmentResult(
            ActivateEquipmentStatus.notOwned,
            item: item,
          );
        }
        if (state.activeEquipmentItemIds.contains(item.id)) {
          return ActivateEquipmentResult(
            ActivateEquipmentStatus.alreadyActive,
            item: item,
          );
        }

        session.save(
          state.copyWith(
            activeEquipmentItemIds: {...state.activeEquipmentItemIds, item.id},
          ),
        );
        return ActivateEquipmentResult(
          ActivateEquipmentStatus.activated,
          item: item,
        );
      });
}

enum DeactivateEquipmentStatus { deactivated, notFound, notActive }

class DeactivateEquipmentResult {
  const DeactivateEquipmentResult(this.status, {this.item});

  final DeactivateEquipmentStatus status;
  final EquipmentItem? item;

  bool get isDeactivated => status == DeactivateEquipmentStatus.deactivated;
}

class DeactivateEquipmentUseCase {
  const DeactivateEquipmentUseCase(
    this._equipmentRepository,
    this._gameSessionRepository,
  );

  final EquipmentRepository _equipmentRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<DeactivateEquipmentResult> execute(String equipmentItemId) =>
      _gameSessionRepository.transact((session) async {
        final item = await _equipmentRepository.getEquipmentItemById(
          equipmentItemId,
        );
        if (item == null) {
          return const DeactivateEquipmentResult(
            DeactivateEquipmentStatus.notFound,
          );
        }

        final state = session.currentState;
        if (!state.activeEquipmentItemIds.contains(item.id)) {
          return DeactivateEquipmentResult(
            DeactivateEquipmentStatus.notActive,
            item: item,
          );
        }

        final activeEquipmentItemIds = {...state.activeEquipmentItemIds}
          ..remove(item.id);
        session.save(
          state.copyWith(activeEquipmentItemIds: activeEquipmentItemIds),
        );
        return DeactivateEquipmentResult(
          DeactivateEquipmentStatus.deactivated,
          item: item,
        );
      });
}

enum UpgradeEquipmentStatus {
  upgraded,
  notFound,
  notOwned,
  maxLevel,
  notEnoughMoney,
}

class UpgradeEquipmentResult {
  const UpgradeEquipmentResult(this.status, {this.item});

  final UpgradeEquipmentStatus status;
  final EquipmentItem? item;

  bool get isUpgraded => status == UpgradeEquipmentStatus.upgraded;
}

class UpgradeEquipmentUseCase {
  const UpgradeEquipmentUseCase(
    this._equipmentRepository,
    this._gameSessionRepository,
  );

  final EquipmentRepository _equipmentRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<UpgradeEquipmentResult> execute(
    String equipmentItemId,
  ) => _gameSessionRepository.transact((session) async {
    final item = await _equipmentRepository.getEquipmentItemById(
      equipmentItemId,
    );
    if (item == null) {
      return const UpgradeEquipmentResult(UpgradeEquipmentStatus.notFound);
    }

    final state = session.currentState;
    if (!state.ownedEquipmentItemIds.contains(item.id)) {
      return UpgradeEquipmentResult(
        UpgradeEquipmentStatus.notOwned,
        item: item,
      );
    }

    final currentLevel = state.equipmentLevels[item.id] ?? 1;
    if (currentLevel >= item.maxLevel) {
      return UpgradeEquipmentResult(
        UpgradeEquipmentStatus.maxLevel,
        item: item,
      );
    }

    final upgradeCost = item.upgradeCostForLevel(currentLevel);
    if (state.money < upgradeCost) {
      return UpgradeEquipmentResult(
        UpgradeEquipmentStatus.notEnoughMoney,
        item: item,
      );
    }

    session.save(
      state.copyWith(
        money: state.money - upgradeCost,
        equipmentLevels: {...state.equipmentLevels, item.id: currentLevel + 1},
      ),
    );
    return UpgradeEquipmentResult(UpgradeEquipmentStatus.upgraded, item: item);
  });
}
