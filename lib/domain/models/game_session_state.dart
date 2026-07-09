import 'developer.dart';
import 'payroll_debt_state.dart';
import 'payroll_priority.dart';

class GameSessionState {
  GameSessionState({
    this.money = 0,
    this.welfareScore = 0,
    this.activeProjectId,
    Map<String, int> projectProgress = const {},
    Map<String, int> outsourceCompletionCounts = const {},
    Map<String, int> runningProductCounts = const {},
    Set<String> hiredDeveloperIds = const {},
    Map<String, Developer> hiredDevelopers = const {},
    List<Developer> developerCandidates = const [],
    this.developerCandidateGeneration = 0,
    Map<String, PayrollPriority> payrollPriorities = const {},
    Map<String, PayrollDebtState> payrollDebts = const {},
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts),
       hiredDeveloperIds = Set.unmodifiable({
         ...hiredDeveloperIds,
         ...hiredDevelopers.keys,
       }),
       hiredDevelopers = Map.unmodifiable(hiredDevelopers),
       developerCandidates = List.unmodifiable(developerCandidates),
       payrollPriorities = Map.unmodifiable(payrollPriorities),
       payrollDebts = Map.unmodifiable(payrollDebts) {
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
    if (developerCandidateGeneration < 0) {
      throw ArgumentError.value(
        developerCandidateGeneration,
        'developerCandidateGeneration',
        '개발자 후보 세대값은 음수일 수 없습니다.',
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
    _validateDeveloperIds(this.hiredDeveloperIds);
    _validateHiredDevelopers(this.hiredDevelopers);
    _validatePayrollPriorities(this.payrollPriorities);
    _validatePayrollDebts(this.payrollDebts);
  }

  final int money;
  final int welfareScore;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> runningProductCounts;
  final Set<String> hiredDeveloperIds;
  final Map<String, Developer> hiredDevelopers;
  final List<Developer> developerCandidates;
  final int developerCandidateGeneration;
  final Map<String, PayrollPriority> payrollPriorities;
  final Map<String, PayrollDebtState> payrollDebts;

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
    Map<String, Developer>? hiredDevelopers,
    List<Developer>? developerCandidates,
    int? developerCandidateGeneration,
    Map<String, PayrollPriority>? payrollPriorities,
    Map<String, PayrollDebtState>? payrollDebts,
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
      hiredDevelopers: hiredDevelopers ?? this.hiredDevelopers,
      developerCandidates: developerCandidates ?? this.developerCandidates,
      developerCandidateGeneration:
          developerCandidateGeneration ?? this.developerCandidateGeneration,
      payrollPriorities: payrollPriorities ?? this.payrollPriorities,
      payrollDebts: payrollDebts ?? this.payrollDebts,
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

  static void _validateHiredDevelopers(Map<String, Developer> developers) {
    for (final entry in developers.entries) {
      if (entry.key != entry.value.id) {
        throw ArgumentError.value(
          developers,
          'hiredDevelopers',
          '고용 개발자 Map의 key와 개발자 ID가 일치해야 합니다: ${entry.key}',
        );
      }
    }
  }

  static void _validatePayrollPriorities(
    Map<String, PayrollPriority> priorities,
  ) {
    for (final developerId in priorities.keys) {
      if (developerId.trim().isEmpty) {
        throw ArgumentError.value(
          priorities,
          'payrollPriorities',
          '급여 우선순위 개발자 ID는 비어 있을 수 없습니다.',
        );
      }
    }
  }

  static void _validatePayrollDebts(Map<String, PayrollDebtState> debts) {
    for (final entry in debts.entries) {
      if (entry.key.trim().isEmpty ||
          entry.value.unpaidAmount < 0 ||
          entry.value.resignationCountdownSeconds < 0) {
        throw ArgumentError.value(
          debts,
          'payrollDebts',
          '체불 개발자 ID는 비어 있을 수 없고 체불 금액과 카운트다운은 음수일 수 없습니다.',
        );
      }
    }
  }
}

const _notProvided = Object();
