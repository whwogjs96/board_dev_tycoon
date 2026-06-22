enum ProjectsStatus { initial, loading, success, error }

class ProjectsUiState {
  const ProjectsUiState({
    required this.status,
    this.outsourceProjects = const [],
    this.productProjects = const [],
    this.errorMessage,
  });

  const ProjectsUiState.initial() : this(status: ProjectsStatus.initial);

  final ProjectsStatus status;
  final List<ProjectListItemUiModel> outsourceProjects;
  final List<ProjectListItemUiModel> productProjects;
  final String? errorMessage;
}

class ProjectListItemUiModel {
  const ProjectListItemUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.gradeLabel,
    required this.categoryLabel,
    required this.badgeLabel,
    required this.requiredCodeLabel,
    required this.primaryRewardLabel,
    required this.requirementsLabel,
    required this.requiresTeam,
    this.secondaryRewardLabel,
  });

  final String id;
  final String name;
  final String description;
  final String gradeLabel;
  final String categoryLabel;
  final String badgeLabel;
  final String requiredCodeLabel;
  final String primaryRewardLabel;
  final String? secondaryRewardLabel;
  final String requirementsLabel;
  final bool requiresTeam;
}
