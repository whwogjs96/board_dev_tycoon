class GameSessionState {
  GameSessionState({
    this.money = 0,
    this.activeProjectId,
    Map<String, int> projectProgress = const {},
    Map<String, int> outsourceCompletionCounts = const {},
    Map<String, int> runningProductCounts = const {},
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts) {
    if (money < 0) {
      throw ArgumentError.value(money, 'money', '보유 자금은 음수일 수 없습니다.');
    }
    for (final entry in projectProgress.entries) {
      if (entry.key.trim().isEmpty || entry.value < 0) {
        throw ArgumentError.value(
          entry,
          'projectProgress',
          '프로젝트 ID는 비어 있을 수 없고 진행도는 음수일 수 없습니다.',
        );
      }
    }
    _validatePositiveCounts(
      outsourceCompletionCounts,
      'outsourceCompletionCounts',
    );
    _validatePositiveCounts(runningProductCounts, 'runningProductCounts');
  }

  final int money;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> runningProductCounts;

  int progressFor(String projectId) => projectProgress[projectId] ?? 0;
  int outsourceCompletionCount(String projectId) =>
      outsourceCompletionCounts[projectId] ?? 0;
  int runningProductCount(String projectId) =>
      runningProductCounts[projectId] ?? 0;

  GameSessionState copyWith({
    int? money,
    Object? activeProjectId = _notProvided,
    Map<String, int>? projectProgress,
    Map<String, int>? outsourceCompletionCounts,
    Map<String, int>? runningProductCounts,
  }) {
    return GameSessionState(
      money: money ?? this.money,
      activeProjectId: identical(activeProjectId, _notProvided)
          ? this.activeProjectId
          : activeProjectId as String?,
      projectProgress: projectProgress ?? this.projectProgress,
      outsourceCompletionCounts:
          outsourceCompletionCounts ?? this.outsourceCompletionCounts,
      runningProductCounts: runningProductCounts ?? this.runningProductCounts,
    );
  }

  static void _validatePositiveCounts(Map<String, int> counts, String name) {
    for (final entry in counts.entries) {
      if (entry.key.trim().isEmpty || entry.value <= 0) {
        throw ArgumentError.value(
          entry,
          name,
          '프로젝트 ID는 비어 있을 수 없고 개수는 0보다 커야 합니다.',
        );
      }
    }
  }
}

const _notProvided = Object();
