import '../../domain/models/game_log_entry.dart';

enum HeaderRiskLevel { stable, warning, danger }

enum HeaderRiskType {
  stable,
  resignation,
  payrollDebt,
  deficit,
  maintenanceShortage,
}

class OfflineSettlementUiModel {
  const OfflineSettlementUiModel({
    required this.id,
    required this.durationLabel,
    required this.wasCapped,
    required this.moneyDeltaLabel,
    required this.operatingIncomeLabel,
    required this.payrollPaidLabel,
    required this.welfarePaidLabel,
    required this.producedCodeLabel,
    required this.appliedCodeLabel,
    required this.maintainedCodeLabel,
    required this.payrollUnpaidLabel,
    required this.disabledWelfareCountLabel,
    required this.resignedDeveloperCountLabel,
    required this.completedProject,
    required this.hasWarning,
  });

  final String id;
  final String durationLabel;
  final bool wasCapped;
  final String moneyDeltaLabel;
  final String operatingIncomeLabel;
  final String payrollPaidLabel;
  final String welfarePaidLabel;
  final String producedCodeLabel;
  final String appliedCodeLabel;
  final String maintainedCodeLabel;
  final String payrollUnpaidLabel;
  final String disabledWelfareCountLabel;
  final String resignedDeveloperCountLabel;
  final bool completedProject;
  final bool hasWarning;
}

class GameLogUiModel {
  const GameLogUiModel({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.timeLabel,
  });

  final String id;
  final GameLogCategory category;
  final String title;
  final String message;
  final String timeLabel;
}
