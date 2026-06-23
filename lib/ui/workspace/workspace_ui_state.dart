enum WorkspaceStatus { loading, success, error }

class WorkspaceUiState {
  const WorkspaceUiState({
    required this.status,
    this.activeProject,
    this.noticeMessage,
    this.errorMessage,
  });

  const WorkspaceUiState.loading() : this(status: WorkspaceStatus.loading);

  final WorkspaceStatus status;
  final ActiveProjectUiModel? activeProject;
  final String? noticeMessage;
  final String? errorMessage;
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
