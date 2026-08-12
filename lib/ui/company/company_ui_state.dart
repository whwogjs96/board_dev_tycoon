import '../../domain/models/welfare_shutdown_priority.dart';

enum CompanyStatus { initial, loading, success, error }

class CompanyUiState {
  const CompanyUiState({
    required this.status,
    this.welfareItems = const [],
    this.equipmentItems = const [],
    this.incentiveItems = const [],
    this.activeEffectSummaryLabels = const [],
    this.equipmentSummaryEffectLabels = const [],
    this.currentNetIncome = 0,
    this.currentNetIncomeLabel = '+0/s',
    this.totalWelfareScoreLabel = '0',
    this.totalUpkeepCostLabel = '0',
    this.activeEquipmentCountLabel = '0',
    this.totalEquipmentLevelLabel = '0',
    this.errorMessage,
    this.noticeMessage,
  });

  const CompanyUiState.initial() : this(status: CompanyStatus.initial);

  final CompanyStatus status;
  final List<WelfareItemUiModel> welfareItems;
  final List<EquipmentItemUiModel> equipmentItems;
  final List<IncentiveItemUiModel> incentiveItems;
  final List<String> activeEffectSummaryLabels;
  final List<String> equipmentSummaryEffectLabels;
  final int currentNetIncome;
  final String currentNetIncomeLabel;
  final String totalWelfareScoreLabel;
  final String totalUpkeepCostLabel;
  final String activeEquipmentCountLabel;
  final String totalEquipmentLevelLabel;
  final String? errorMessage;
  final String? noticeMessage;
}

class IncentiveItemUiModel {
  const IncentiveItemUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.costLabel,
    required this.durationLabel,
    required this.effectLabel,
    required this.remainingTimeLabel,
    required this.isActive,
    required this.canGrant,
  });

  final String id;
  final String name;
  final String description;
  final String costLabel;
  final String durationLabel;
  final String effectLabel;
  final String remainingTimeLabel;
  final bool isActive;
  final bool canGrant;
}

class EquipmentItemUiModel {
  const EquipmentItemUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.purchaseCostLabel,
    required this.upgradeCostLabel,
    required this.levelLabel,
    required this.purchaseCost,
    required this.upgradeCost,
    required this.currentLevel,
    required this.effectLabels,
    required this.currentEffectLabels,
    required this.nextLevelEffectLabels,
    required this.activationDeltaLabels,
    required this.isOwned,
    required this.isActive,
    required this.isUnlocked,
    required this.canPurchase,
    required this.unlockConditionLabels,
    required this.canUpgrade,
    required this.isMaxLevel,
  });

  final String id;
  final String name;
  final String description;
  final String purchaseCostLabel;
  final String upgradeCostLabel;
  final String levelLabel;
  final int purchaseCost;
  final int upgradeCost;
  final int currentLevel;
  final List<String> effectLabels;
  final List<String> currentEffectLabels;
  final List<String> nextLevelEffectLabels;
  final List<String> activationDeltaLabels;
  final bool isOwned;
  final bool isActive;
  final bool isUnlocked;
  final bool canPurchase;
  final List<String> unlockConditionLabels;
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
    required this.activationNetIncome,
    required this.activationNetIncomeLabel,
    required this.activationMakesDeficit,
    required this.effectLabels,
    required this.activeEffectLabels,
    required this.activationDeltaLabels,
    required this.isOwned,
    required this.isActive,
    required this.isUnlocked,
    required this.canPurchase,
    required this.unlockConditionLabels,
    required this.shutdownPriority,
    required this.shutdownPriorityLabel,
  });

  final String id;
  final String name;
  final String description;
  final String purchaseCostLabel;
  final String welfareScoreLabel;
  final String upkeepCostLabel;
  final int activationNetIncome;
  final String activationNetIncomeLabel;
  final bool activationMakesDeficit;
  final List<String> effectLabels;
  final List<String> activeEffectLabels;
  final List<String> activationDeltaLabels;
  final bool isOwned;
  final bool isActive;
  final bool isUnlocked;
  final bool canPurchase;
  final List<String> unlockConditionLabels;
  final WelfareShutdownPriority shutdownPriority;
  final String shutdownPriorityLabel;
}
