enum WorkspaceStatus { loading, success, error }

class WorkspaceUiState {
  const WorkspaceUiState({
    required this.status,
    this.codeFlow = const CodeFlowUiModel.empty(),
    this.activeProject,
    this.pendingEvent,
    this.activeEventLabels = const [],
    this.noticeMessage,
    this.errorMessage,
  });

  const WorkspaceUiState.loading() : this(status: WorkspaceStatus.loading);

  final WorkspaceStatus status;
  final CodeFlowUiModel codeFlow;
  final ActiveProjectUiModel? activeProject;
  final ActiveEventUiModel? pendingEvent;
  final List<String> activeEventLabels;
  final String? noticeMessage;
  final String? errorMessage;
}

class ActiveEventUiModel {
  const ActiveEventUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.effectLabel,
    required this.remainingLabel,
  });

  final String id;
  final String name;
  final String description;
  final String effectLabel;
  final String remainingLabel;
}

class CodeFlowUiModel {
  const CodeFlowUiModel({
    required this.productionLabel,
    required this.maintenanceLabel,
    required this.projectInputLabel,
    required this.incomeLabel,
    required this.payrollExpenseLabel,
    required this.welfareExpenseLabel,
    required this.netIncomeLabel,
    required this.statusLabel,
    required this.isStable,
  });

  const CodeFlowUiModel.empty()
    : productionLabel = '0/s',
      maintenanceLabel = '0/s',
      projectInputLabel = '0/s',
      incomeLabel = '+0/s',
      payrollExpenseLabel = '-0/s',
      welfareExpenseLabel = '-0/s',
      netIncomeLabel = '+0/s',
      statusLabel = '안정',
      isStable = true;

  final String productionLabel;
  final String maintenanceLabel;
  final String projectInputLabel;
  final String incomeLabel;
  final String payrollExpenseLabel;
  final String welfareExpenseLabel;
  final String netIncomeLabel;
  final String statusLabel;
  final bool isStable;
}

class ActiveProjectUiModel {
  const ActiveProjectUiModel({
    required this.id,
    required this.name,
    required this.categoryLabel,
    required this.gradeLabel,
    required this.progress,
    required this.requiredCode,
    required this.rewardLabel,
  });

  final String id;
  final String name;
  final String categoryLabel;
  final String gradeLabel;
  final int progress;
  final int requiredCode;
  final String rewardLabel;

  double get progressRatio => progress / requiredCode;
}
