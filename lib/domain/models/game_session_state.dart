class GameSessionState {
  GameSessionState({
    this.money = 0,
    this.welfareScore = 0,
    this.activeProjectId,
    Map<String, int> projectProgress = const {},
    Map<String, int> outsourceCompletionCounts = const {},
    Map<String, int> runningProductCounts = const {},
    Set<String> hiredDeveloperIds = const {},
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts),
       hiredDeveloperIds = Set.unmodifiable(hiredDeveloperIds) {
    if (money < 0) {
      throw ArgumentError.value(money, 'money', '보유 자금은 음수일 수 없습니다.');
    }
    if (welfareScore < 0) {
      throw ArgumentError.value(
        welfareScore,
        'welfareScore',
        '복지 점수는 음수일 수 없습니다.',
      );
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
    _validateDeveloperIds(hiredDeveloperIds);
  }

  final int money;
  final int welfareScore;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> runningProductCounts;
  final Set<String> hiredDeveloperIds;

  int progressFor(String projectId) => projectProgress[projectId] ?? 0;
  int outsourceCompletionCount(String projectId) =>
      outsourceCompletionCounts[projectId] ?? 0;
  int runningProductCount(String projectId) =>
      runningProductCounts[projectId] ?? 0;
  bool isDeveloperHired(String developerId) =>
      hiredDeveloperIds.contains(developerId);

  GameSessionState copyWith({
    int? money,
    int? welfareScore,
    Object? activeProjectId = _notProvided,
    Map<String, int>? projectProgress,
    Map<String, int>? outsourceCompletionCounts,
    Map<String, int>? runningProductCounts,
    Set<String>? hiredDeveloperIds,
  }) {
    return GameSessionState(
      money: money ?? this.money,
      welfareScore: welfareScore ?? this.welfareScore,
      activeProjectId: identical(activeProjectId, _notProvided)
          ? this.activeProjectId
          : activeProjectId as String?,
      projectProgress: projectProgress ?? this.projectProgress,
      outsourceCompletionCounts:
          outsourceCompletionCounts ?? this.outsourceCompletionCounts,
      runningProductCounts: runningProductCounts ?? this.runningProductCounts,
      hiredDeveloperIds: hiredDeveloperIds ?? this.hiredDeveloperIds,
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

  static void _validateDeveloperIds(Set<String> developerIds) {
    for (final developerId in developerIds) {
      if (developerId.trim().isEmpty) {
        throw ArgumentError.value(
          developerIds,
          'hiredDeveloperIds',
          '고용된 개발자 ID는 비어 있을 수 없습니다.',
        );
      }
    }
  }
}

const _notProvided = Object();
