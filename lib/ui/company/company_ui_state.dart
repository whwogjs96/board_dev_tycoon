import '../../domain/models/welfare_shutdown_priority.dart';

enum CompanyStatus { initial, loading, success, error }

class CompanyUiState {
  const CompanyUiState({
    required this.status,
    this.welfareItems = const [],
    this.equipmentItems = const [],
    this.totalWelfareScoreLabel = '0',
    this.totalUpkeepCostLabel = '0',
    this.errorMessage,
    this.noticeMessage,
  });

  const CompanyUiState.initial() : this(status: CompanyStatus.initial);

  final CompanyStatus status;
  final List<WelfareItemUiModel> welfareItems;
  final List<EquipmentItemUiModel> equipmentItems;
  final String totalWelfareScoreLabel;
  final String totalUpkeepCostLabel;
  final String? errorMessage;
  final String? noticeMessage;
}

class EquipmentItemUiModel {
  const EquipmentItemUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCostLabel,
    required this.upgradeCostLabel,
    required this.levelLabel,
    required this.effectLabels,
    required this.isOwned,
    required this.isActive,
    required this.canPurchase,
    required this.canUpgrade,
    required this.isMaxLevel,
  });

  final String id;
  final String name;
  final String description;
  final String purchaseCostLabel;
  final String upgradeCostLabel;
  final String levelLabel;
  final List<String> effectLabels;
  final bool isOwned;
  final bool isActive;
  final bool canPurchase;
  final bool canUpgrade;
  final bool isMaxLevel;
}

class WelfareItemUiModel {
  const WelfareItemUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCostLabel,
    required this.welfareScoreLabel,
    required this.upkeepCostLabel,
    required this.effectLabels,
    required this.isOwned,
    required this.isActive,
    required this.canPurchase,
    required this.shutdownPriority,
    required this.shutdownPriorityLabel,
  });

  final String id;
  final String name;
  final String description;
  final String purchaseCostLabel;
  final String welfareScoreLabel;
  final String upkeepCostLabel;
  final List<String> effectLabels;
  final bool isOwned;
  final bool isActive;
  final bool canPurchase;
  final WelfareShutdownPriority shutdownPriority;
  final String shutdownPriorityLabel;
}
