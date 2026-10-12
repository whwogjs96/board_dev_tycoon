import 'active_incentive.dart';
import 'active_event.dart';
import 'developer.dart';
import 'game_log_entry.dart';
import 'payroll_debt_state.dart';
import 'payroll_priority.dart';
import 'welfare_shutdown_priority.dart';

class GameSessionState {
  GameSessionState({
    this.money = 0,
    this.welfareScore = 0,
    this.activeProjectId,
    Map<String, int> projectProgress = const {},
    Map<String, int> outsourceCompletionCounts = const {},
    Map<String, int> productCompletionCounts = const {},
    Map<String, int> runningProductCounts = const {},
    Set<String> hiredDeveloperIds = const {},
    Map<String, Developer> hiredDevelopers = const {},
    List<Developer> developerCandidates = const [],
    this.developerCandidateGeneration = 0,
    Set<String> ownedWelfareItemIds = const {},
    Set<String> activeWelfareItemIds = const {},
    Map<String, WelfareShutdownPriority> welfareShutdownPriorities = const {},
    this.welfareAutoDisableNotificationsEnabled = true,
    Set<String> ownedEquipmentItemIds = const {},
    Set<String> activeEquipmentItemIds = const {},
    Map<String, int> equipmentLevels = const {},
    Map<String, ActiveIncentive> activeIncentives = const {},
    this.pendingActiveEvent,
    Map<String, ActiveEvent> activeEvents = const {},
    this.activePlayStats = const ActivePlayStats(),
    List<GameLogEntry> gameLogs = const [],
    Map<String, PayrollPriority> payrollPriorities = const {},
    Map<String, PayrollDebtState> payrollDebts = const {},
    Map<String, int> payrollAccrualRemainders = const {},
    Map<String, int> payrollDebtReductionRemainders = const {},
    Map<String, int> payrollDebtAllocationCredits = const {},
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       productCompletionCounts = Map.unmodifiable(productCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts),
       hiredDeveloperIds = Set.unmodifiable({
         ...hiredDeveloperIds,
         ...hiredDevelopers.keys,
       }),
       hiredDevelopers = Map.unmodifiable(hiredDevelopers),
       developerCandidates = List.unmodifiable(developerCandidates),
       ownedWelfareItemIds = Set.unmodifiable(ownedWelfareItemIds),
       activeWelfareItemIds = Set.unmodifiable(activeWelfareItemIds),
       welfareShutdownPriorities = Map.unmodifiable(welfareShutdownPriorities),
       ownedEquipmentItemIds = Set.unmodifiable(ownedEquipmentItemIds),
       activeEquipmentItemIds = Set.unmodifiable(activeEquipmentItemIds),
       equipmentLevels = Map.unmodifiable(equipmentLevels),
       activeIncentives = Map.unmodifiable(activeIncentives),
       activeEvents = Map.unmodifiable(activeEvents),
       gameLogs = List.unmodifiable(gameLogs),
       payrollPriorities = Map.unmodifiable(payrollPriorities),
       payrollDebts = Map.unmodifiable(payrollDebts),
       payrollAccrualRemainders = Map.unmodifiable(payrollAccrualRemainders),
       payrollDebtReductionRemainders = Map.unmodifiable(
         payrollDebtReductionRemainders,
       ),
       payrollDebtAllocationCredits = Map.unmodifiable(
         payrollDebtAllocationCredits,
       ) {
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
    _validatePositiveCounts(productCompletionCounts, 'productCompletionCounts');
    _validatePositiveCounts(runningProductCounts, 'runningProductCounts');
    _validateDeveloperIds(this.hiredDeveloperIds);
    _validateHiredDevelopers(this.hiredDevelopers);
    _validateWelfareItemIds(this.ownedWelfareItemIds, 'ownedWelfareItemIds');
    _validateWelfareItemIds(this.activeWelfareItemIds, 'activeWelfareItemIds');
    _validateActiveWelfareItems(
      this.ownedWelfareItemIds,
      this.activeWelfareItemIds,
    );
    _validateWelfareShutdownPriorities(
      this.ownedWelfareItemIds,
      this.welfareShutdownPriorities,
    );
    _validateEquipmentItemIds(
      this.ownedEquipmentItemIds,
      'ownedEquipmentItemIds',
    );
    _validateEquipmentItemIds(
      this.activeEquipmentItemIds,
      'activeEquipmentItemIds',
    );
    _validateActiveEquipmentItems(
      this.ownedEquipmentItemIds,
      this.activeEquipmentItemIds,
    );
    _validateEquipmentLevels(this.ownedEquipmentItemIds, this.equipmentLevels);
    _validateActiveIncentives(this.activeIncentives);
    _validatePendingActiveEvent(pendingActiveEvent);
    _validateActiveEvents(this.activeEvents);
    _validateActivePlayStats(activePlayStats);
    _validateGameLogs(this.gameLogs);
    _validatePayrollPriorities(this.payrollPriorities);
    _validatePayrollDebts(this.payrollDebts);
    _validatePayrollAccrualRemainders(this.payrollAccrualRemainders);
    _validatePayrollDebtReductionRemainders(
      this.payrollDebtReductionRemainders,
    );
    _validatePayrollDebtAllocationCredits(this.payrollDebtAllocationCredits);
  }

  final int money;
  final int welfareScore;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> productCompletionCounts;
  final Map<String, int> runningProductCounts;
  final Set<String> hiredDeveloperIds;
  final Map<String, Developer> hiredDevelopers;
  final List<Developer> developerCandidates;
  final int developerCandidateGeneration;
  final Set<String> ownedWelfareItemIds;
  final Set<String> activeWelfareItemIds;
  final Map<String, WelfareShutdownPriority> welfareShutdownPriorities;
  final bool welfareAutoDisableNotificationsEnabled;
  final Set<String> ownedEquipmentItemIds;
  final Set<String> activeEquipmentItemIds;
  final Map<String, int> equipmentLevels;
  final Map<String, ActiveIncentive> activeIncentives;
  final PendingActiveEvent? pendingActiveEvent;
  final Map<String, ActiveEvent> activeEvents;
  final ActivePlayStats activePlayStats;
  final List<GameLogEntry> gameLogs;
  final Map<String, PayrollPriority> payrollPriorities;
  final Map<String, PayrollDebtState> payrollDebts;
  final Map<String, int> payrollAccrualRemainders;
  final Map<String, int> payrollDebtReductionRemainders;
  final Map<String, int> payrollDebtAllocationCredits;

  int progressFor(String projectId) => projectProgress[projectId] ?? 0;
  int outsourceCompletionCount(String projectId) =>
      outsourceCompletionCounts[projectId] ?? 0;
  int productCompletionCount(String projectId) =>
      productCompletionCounts[projectId] ?? 0;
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
    Map<String, int>? productCompletionCounts,
    Map<String, int>? runningProductCounts,
    Set<String>? hiredDeveloperIds,
    Map<String, Developer>? hiredDevelopers,
    List<Developer>? developerCandidates,
    int? developerCandidateGeneration,
    Set<String>? ownedWelfareItemIds,
    Set<String>? activeWelfareItemIds,
    Map<String, WelfareShutdownPriority>? welfareShutdownPriorities,
    bool? welfareAutoDisableNotificationsEnabled,
    Set<String>? ownedEquipmentItemIds,
    Set<String>? activeEquipmentItemIds,
    Map<String, int>? equipmentLevels,
    Map<String, ActiveIncentive>? activeIncentives,
    Object? pendingActiveEvent = _notProvided,
    Map<String, ActiveEvent>? activeEvents,
    ActivePlayStats? activePlayStats,
    List<GameLogEntry>? gameLogs,
    Map<String, PayrollPriority>? payrollPriorities,
    Map<String, PayrollDebtState>? payrollDebts,
    Map<String, int>? payrollAccrualRemainders,
    Map<String, int>? payrollDebtReductionRemainders,
    Map<String, int>? payrollDebtAllocationCredits,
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
      productCompletionCounts:
          productCompletionCounts ?? this.productCompletionCounts,
      runningProductCounts: runningProductCounts ?? this.runningProductCounts,
      hiredDeveloperIds: hiredDeveloperIds ?? this.hiredDeveloperIds,
      hiredDevelopers: hiredDevelopers ?? this.hiredDevelopers,
      developerCandidates: developerCandidates ?? this.developerCandidates,
      developerCandidateGeneration:
          developerCandidateGeneration ?? this.developerCandidateGeneration,
      ownedWelfareItemIds: ownedWelfareItemIds ?? this.ownedWelfareItemIds,
      activeWelfareItemIds: activeWelfareItemIds ?? this.activeWelfareItemIds,
      welfareShutdownPriorities:
          welfareShutdownPriorities ?? this.welfareShutdownPriorities,
      welfareAutoDisableNotificationsEnabled:
          welfareAutoDisableNotificationsEnabled ??
          this.welfareAutoDisableNotificationsEnabled,
      ownedEquipmentItemIds:
          ownedEquipmentItemIds ?? this.ownedEquipmentItemIds,
      activeEquipmentItemIds:
          activeEquipmentItemIds ?? this.activeEquipmentItemIds,
      equipmentLevels: equipmentLevels ?? this.equipmentLevels,
      activeIncentives: activeIncentives ?? this.activeIncentives,
      pendingActiveEvent: identical(pendingActiveEvent, _notProvided)
          ? this.pendingActiveEvent
          : pendingActiveEvent as PendingActiveEvent?,
      activeEvents: activeEvents ?? this.activeEvents,
      activePlayStats: activePlayStats ?? this.activePlayStats,
      gameLogs: gameLogs ?? this.gameLogs,
      payrollPriorities: payrollPriorities ?? this.payrollPriorities,
      payrollDebts: payrollDebts ?? this.payrollDebts,
      payrollAccrualRemainders:
          payrollAccrualRemainders ?? this.payrollAccrualRemainders,
      payrollDebtReductionRemainders:
          payrollDebtReductionRemainders ?? this.payrollDebtReductionRemainders,
      payrollDebtAllocationCredits:
          payrollDebtAllocationCredits ?? this.payrollDebtAllocationCredits,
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

  static void _validateWelfareItemIds(Set<String> itemIds, String name) {
    for (final itemId in itemIds) {
      if (itemId.trim().isEmpty) {
        throw ArgumentError.value(itemIds, name, '복지 ID는 비어 있을 수 없습니다.');
      }
    }
  }

  static void _validateActiveWelfareItems(
    Set<String> ownedItemIds,
    Set<String> activeItemIds,
  ) {
    for (final itemId in activeItemIds) {
      if (!ownedItemIds.contains(itemId)) {
        throw ArgumentError.value(
          activeItemIds,
          'activeWelfareItemIds',
          '구매하지 않은 복지는 활성화할 수 없습니다: $itemId',
        );
      }
    }
  }

  static void _validateWelfareShutdownPriorities(
    Set<String> ownedItemIds,
    Map<String, WelfareShutdownPriority> priorities,
  ) {
    for (final itemId in priorities.keys) {
      if (itemId.trim().isEmpty) {
        throw ArgumentError.value(
          priorities,
          'welfareShutdownPriorities',
          '복지 비활성화 우선순위 ID는 비어 있을 수 없습니다.',
        );
      }
      if (!ownedItemIds.contains(itemId)) {
        throw ArgumentError.value(
          priorities,
          'welfareShutdownPriorities',
          '구매하지 않은 복지에는 비활성화 우선순위를 설정할 수 없습니다: $itemId',
        );
      }
    }
  }

  static void _validateEquipmentItemIds(Set<String> itemIds, String name) {
    for (final itemId in itemIds) {
      if (itemId.trim().isEmpty) {
        throw ArgumentError.value(itemIds, name, '장비 ID는 비어 있을 수 없습니다.');
      }
    }
  }

  static void _validateActiveEquipmentItems(
    Set<String> ownedItemIds,
    Set<String> activeItemIds,
  ) {
    for (final itemId in activeItemIds) {
      if (!ownedItemIds.contains(itemId)) {
        throw ArgumentError.value(
          activeItemIds,
          'activeEquipmentItemIds',
          '구매하지 않은 장비는 활성화할 수 없습니다: $itemId',
        );
      }
    }
  }

  static void _validateEquipmentLevels(
    Set<String> ownedItemIds,
    Map<String, int> levels,
  ) {
    for (final entry in levels.entries) {
      if (entry.key.trim().isEmpty || entry.value <= 0) {
        throw ArgumentError.value(
          levels,
          'equipmentLevels',
          '장비 ID는 비어 있을 수 없고 레벨은 0보다 커야 합니다.',
        );
      }
      if (!ownedItemIds.contains(entry.key)) {
        throw ArgumentError.value(
          levels,
          'equipmentLevels',
          '구매하지 않은 장비에는 레벨을 저장할 수 없습니다: ${entry.key}',
        );
      }
    }
  }

  static void _validateActiveIncentives(
    Map<String, ActiveIncentive> activeIncentives,
  ) {
    for (final entry in activeIncentives.entries) {
      if (entry.key != entry.value.id) {
        throw ArgumentError.value(
          activeIncentives,
          'activeIncentives',
          '활성 인센티브 Map의 key와 인센티브 ID가 일치해야 합니다: ${entry.key}',
        );
      }
    }
  }

  static void _validatePendingActiveEvent(PendingActiveEvent? event) {
    if (event == null) {
      return;
    }
    if (event.definitionId.trim().isEmpty ||
        event.expiresAt.isBefore(event.createdAt)) {
      throw ArgumentError.value(
        event,
        'pendingActiveEvent',
        '대기 이벤트 ID는 비어 있을 수 없고 만료 시각은 생성 시각보다 빠를 수 없습니다.',
      );
    }
  }

  static void _validateActiveEvents(Map<String, ActiveEvent> events) {
    for (final entry in events.entries) {
      if (entry.key != entry.value.definitionId ||
          entry.value.endsAt.isBefore(entry.value.startedAt)) {
        throw ArgumentError.value(
          events,
          'activeEvents',
          '활성 이벤트 Map의 key와 이벤트 ID가 일치해야 하며 종료 시각은 시작 시각보다 빠를 수 없습니다: ${entry.key}',
        );
      }
    }
  }

  static void _validateActivePlayStats(ActivePlayStats stats) {
    if (stats.recentClickTimes.length > activePlayRequiredClicks) {
      throw ArgumentError.value(
        stats,
        'activePlayStats',
        '최근 클릭 시각은 $activePlayRequiredClicks개까지만 보관할 수 있습니다.',
      );
    }
  }

  static void _validateGameLogs(List<GameLogEntry> gameLogs) {
    final ids = <String>{};
    for (final log in gameLogs) {
      if (!ids.add(log.id)) {
        throw ArgumentError.value(gameLogs, 'gameLogs', '로그 ID가 중복됩니다.');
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

  static void _validatePayrollAccrualRemainders(Map<String, int> remainders) {
    for (final entry in remainders.entries) {
      if (entry.key.trim().isEmpty || entry.value < 0) {
        throw ArgumentError.value(
          remainders,
          'payrollAccrualRemainders',
          '급여 누적 개발자 ID는 비어 있을 수 없고 나머지는 음수일 수 없습니다.',
        );
      }
    }
  }

  static void _validatePayrollDebtReductionRemainders(
    Map<String, int> remainders,
  ) {
    for (final entry in remainders.entries) {
      if (entry.key.trim().isEmpty || entry.value < 0 || entry.value >= 100) {
        throw ArgumentError.value(
          remainders,
          'payrollDebtReductionRemainders',
          '체불 감면 개발자 ID는 비어 있을 수 없고 나머지는 0 이상 100 미만이어야 합니다.',
        );
      }
    }
  }

  static void _validatePayrollDebtAllocationCredits(Map<String, int> credits) {
    for (final developerId in credits.keys) {
      if (developerId.trim().isEmpty) {
        throw ArgumentError.value(
          credits,
          'payrollDebtAllocationCredits',
          '체불 배분 크레딧 개발자 ID는 비어 있을 수 없습니다.',
        );
      }
    }
  }
}

const _notProvided = Object();
