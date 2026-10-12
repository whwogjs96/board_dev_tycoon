import '../../domain/models/active_event.dart';
import '../../domain/models/active_incentive.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/payroll_debt_state.dart';
import '../../domain/models/payroll_priority.dart';
import '../../domain/models/welfare_shutdown_priority.dart';
import 'developer_dto.dart';

class GameSaveDto {
  GameSaveDto({
    required this.schemaVersion,
    required this.money,
    required this.welfareScore,
    required this.activeProjectId,
    required Map<String, int> projectProgress,
    required Map<String, int> outsourceCompletionCounts,
    required Map<String, int> productCompletionCounts,
    required Map<String, int> runningProductCounts,
    required Set<String> hiredDeveloperIds,
    Map<String, DeveloperDto> hiredDevelopers = const {},
    List<DeveloperDto> developerCandidates = const [],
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
    required this.lastSavedAt,
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       productCompletionCounts = Map.unmodifiable(productCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts),
       hiredDeveloperIds = Set.unmodifiable(hiredDeveloperIds),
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
    if (schemaVersion != currentSchemaVersion) {
      throw FormatException('지원하지 않는 저장 버전입니다: $schemaVersion');
    }
    GameSessionState(
      money: money,
      welfareScore: welfareScore,
      activeProjectId: activeProjectId,
      projectProgress: this.projectProgress,
      outsourceCompletionCounts: this.outsourceCompletionCounts,
      productCompletionCounts: this.productCompletionCounts,
      runningProductCounts: this.runningProductCounts,
      hiredDeveloperIds: this.hiredDeveloperIds,
      hiredDevelopers: this.hiredDevelopers.map(
        (id, developer) => MapEntry(id, developer.toDomain()),
      ),
      developerCandidates: this.developerCandidates
          .map((developer) => developer.toDomain())
          .toList(growable: false),
      developerCandidateGeneration: developerCandidateGeneration,
      ownedWelfareItemIds: this.ownedWelfareItemIds,
      activeWelfareItemIds: this.activeWelfareItemIds,
      welfareShutdownPriorities: this.welfareShutdownPriorities,
      welfareAutoDisableNotificationsEnabled:
          welfareAutoDisableNotificationsEnabled,
      ownedEquipmentItemIds: this.ownedEquipmentItemIds,
      activeEquipmentItemIds: this.activeEquipmentItemIds,
      equipmentLevels: this.equipmentLevels,
      activeIncentives: this.activeIncentives,
      pendingActiveEvent: pendingActiveEvent,
      activeEvents: this.activeEvents,
      activePlayStats: activePlayStats,
      gameLogs: this.gameLogs,
      payrollPriorities: this.payrollPriorities,
      payrollDebts: this.payrollDebts,
      payrollAccrualRemainders: this.payrollAccrualRemainders,
      payrollDebtReductionRemainders: this.payrollDebtReductionRemainders,
      payrollDebtAllocationCredits: this.payrollDebtAllocationCredits,
    );
  }

  factory GameSaveDto.fromDomain(
    GameSessionState state, {
    required DateTime savedAt,
  }) {
    return GameSaveDto(
      schemaVersion: currentSchemaVersion,
      money: state.money,
      welfareScore: state.welfareScore,
      activeProjectId: state.activeProjectId,
      projectProgress: state.projectProgress,
      outsourceCompletionCounts: state.outsourceCompletionCounts,
      productCompletionCounts: state.productCompletionCounts,
      runningProductCounts: state.runningProductCounts,
      hiredDeveloperIds: state.hiredDeveloperIds,
      hiredDevelopers: state.hiredDevelopers.map(
        (id, developer) => MapEntry(id, DeveloperDto.fromDomain(developer)),
      ),
      developerCandidates: state.developerCandidates
          .map(DeveloperDto.fromDomain)
          .toList(growable: false),
      developerCandidateGeneration: state.developerCandidateGeneration,
      ownedWelfareItemIds: state.ownedWelfareItemIds,
      activeWelfareItemIds: state.activeWelfareItemIds,
      welfareShutdownPriorities: state.welfareShutdownPriorities,
      welfareAutoDisableNotificationsEnabled:
          state.welfareAutoDisableNotificationsEnabled,
      ownedEquipmentItemIds: state.ownedEquipmentItemIds,
      activeEquipmentItemIds: state.activeEquipmentItemIds,
      equipmentLevels: state.equipmentLevels,
      activeIncentives: state.activeIncentives,
      pendingActiveEvent: state.pendingActiveEvent,
      activeEvents: state.activeEvents,
      activePlayStats: state.activePlayStats,
      gameLogs: state.gameLogs,
      payrollPriorities: state.payrollPriorities,
      payrollDebts: state.payrollDebts,
      payrollAccrualRemainders: state.payrollAccrualRemainders,
      payrollDebtReductionRemainders: state.payrollDebtReductionRemainders,
      payrollDebtAllocationCredits: state.payrollDebtAllocationCredits,
      lastSavedAt: savedAt.toUtc(),
    );
  }

  factory GameSaveDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion');
    final runningProductCounts = _readIntMap(json, 'runningProductCounts');
    final productCompletionCounts = json.containsKey('productCompletionCounts')
        ? _readIntMap(json, 'productCompletionCounts')
        : runningProductCounts;
    return GameSaveDto(
      schemaVersion: schemaVersion,
      money: _readInt(json, 'money'),
      welfareScore: _readOptionalInt(json, 'welfareScore', defaultValue: 0),
      activeProjectId: _readNullableString(json, 'activeProjectId'),
      projectProgress: _readIntMap(json, 'projectProgress'),
      outsourceCompletionCounts: _readIntMap(json, 'outsourceCompletionCounts'),
      productCompletionCounts: productCompletionCounts,
      runningProductCounts: runningProductCounts,
      hiredDeveloperIds: _readOptionalStringSet(json, 'hiredDeveloperIds'),
      hiredDevelopers: _readOptionalDeveloperMap(json, 'hiredDevelopers'),
      developerCandidates: _readOptionalDeveloperList(
        json,
        'developerCandidates',
      ),
      developerCandidateGeneration: _readOptionalInt(
        json,
        'developerCandidateGeneration',
        defaultValue: 0,
      ),
      ownedWelfareItemIds: _readOptionalStringSet(json, 'ownedWelfareItemIds'),
      activeWelfareItemIds: _readOptionalStringSet(
        json,
        'activeWelfareItemIds',
      ),
      welfareShutdownPriorities: _readOptionalWelfareShutdownPriorities(
        json,
        'welfareShutdownPriorities',
      ),
      welfareAutoDisableNotificationsEnabled: _readOptionalBool(
        json,
        'welfareAutoDisableNotificationsEnabled',
        defaultValue: true,
      ),
      ownedEquipmentItemIds: _readOptionalStringSet(
        json,
        'ownedEquipmentItemIds',
      ),
      activeEquipmentItemIds: _readOptionalStringSet(
        json,
        'activeEquipmentItemIds',
      ),
      equipmentLevels: _readOptionalIntMap(json, 'equipmentLevels'),
      activeIncentives: _readOptionalActiveIncentives(json, 'activeIncentives'),
      pendingActiveEvent: _readOptionalPendingActiveEvent(
        json,
        'pendingActiveEvent',
      ),
      activeEvents: _readOptionalActiveEvents(json, 'activeEvents'),
      activePlayStats: _readOptionalActivePlayStats(json, 'activePlayStats'),
      gameLogs: _readOptionalGameLogs(json, 'gameLogs'),
      payrollPriorities: _readOptionalPayrollPriorities(
        json,
        'payrollPriorities',
      ),
      payrollDebts: _readOptionalPayrollDebts(json, 'payrollDebts'),
      payrollAccrualRemainders: _readOptionalIntMap(
        json,
        'payrollAccrualRemainders',
      ),
      payrollDebtReductionRemainders: _readOptionalIntMap(
        json,
        'payrollDebtReductionRemainders',
      ),
      payrollDebtAllocationCredits: _readOptionalIntMap(
        json,
        'payrollDebtAllocationCredits',
      ),
      lastSavedAt: _readDateTime(json, 'lastSavedAt'),
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final int money;
  final int welfareScore;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> productCompletionCounts;
  final Map<String, int> runningProductCounts;
  final Set<String> hiredDeveloperIds;
  final Map<String, DeveloperDto> hiredDevelopers;
  final List<DeveloperDto> developerCandidates;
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
  final DateTime lastSavedAt;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'money': money,
      'welfareScore': welfareScore,
      'activeProjectId': activeProjectId,
      'projectProgress': projectProgress,
      'outsourceCompletionCounts': outsourceCompletionCounts,
      'productCompletionCounts': productCompletionCounts,
      'runningProductCounts': runningProductCounts,
      'hiredDeveloperIds': hiredDeveloperIds.toList(growable: false),
      'hiredDevelopers': hiredDevelopers.map(
        (id, developer) => MapEntry(id, developer.toJson()),
      ),
      'developerCandidates': developerCandidates
          .map((developer) => developer.toJson())
          .toList(growable: false),
      'developerCandidateGeneration': developerCandidateGeneration,
      'ownedWelfareItemIds': ownedWelfareItemIds.toList(growable: false),
      'activeWelfareItemIds': activeWelfareItemIds.toList(growable: false),
      'welfareShutdownPriorities': welfareShutdownPriorities.map(
        (id, priority) => MapEntry(id, priority.name),
      ),
      'welfareAutoDisableNotificationsEnabled':
          welfareAutoDisableNotificationsEnabled,
      'ownedEquipmentItemIds': ownedEquipmentItemIds.toList(growable: false),
      'activeEquipmentItemIds': activeEquipmentItemIds.toList(growable: false),
      'equipmentLevels': equipmentLevels,
      'activeIncentives': activeIncentives.map(
        (id, incentive) => MapEntry(id, incentive.remainingSeconds),
      ),
      'pendingActiveEvent': pendingActiveEvent == null
          ? null
          : {
              'definitionId': pendingActiveEvent!.definitionId,
              'createdAt': pendingActiveEvent!.createdAt
                  .toUtc()
                  .toIso8601String(),
              'expiresAt': pendingActiveEvent!.expiresAt
                  .toUtc()
                  .toIso8601String(),
            },
      'activeEvents': activeEvents.map(
        (id, event) => MapEntry(id, {
          'definitionId': event.definitionId,
          'startedAt': event.startedAt.toUtc().toIso8601String(),
          'endsAt': event.endsAt.toUtc().toIso8601String(),
        }),
      ),
      'activePlayStats': {
        'recentClickTimes': activePlayStats.recentClickTimes
            .map((time) => time.toUtc().toIso8601String())
            .toList(growable: false),
      },
      'gameLogs': gameLogs
          .map(
            (log) => {
              'id': log.id,
              'category': log.category.name,
              'title': log.title,
              'message': log.message,
              'createdAt': log.createdAt.toUtc().toIso8601String(),
            },
          )
          .toList(growable: false),
      'payrollPriorities': payrollPriorities.map(
        (id, priority) => MapEntry(id, priority.name),
      ),
      'payrollDebts': payrollDebts.map(
        (id, debt) => MapEntry(id, {
          'unpaidAmount': debt.unpaidAmount,
          'resignationCountdownSeconds': debt.resignationCountdownSeconds,
        }),
      ),
      'payrollAccrualRemainders': payrollAccrualRemainders,
      'payrollDebtReductionRemainders': payrollDebtReductionRemainders,
      'payrollDebtAllocationCredits': payrollDebtAllocationCredits,
      'lastSavedAt': lastSavedAt.toUtc().toIso8601String(),
    };
  }

  GameSessionState toDomain() {
    return GameSessionState(
      money: money,
      welfareScore: welfareScore,
      activeProjectId: activeProjectId,
      projectProgress: projectProgress,
      outsourceCompletionCounts: outsourceCompletionCounts,
      productCompletionCounts: productCompletionCounts,
      runningProductCounts: runningProductCounts,
      hiredDeveloperIds: hiredDeveloperIds,
      hiredDevelopers: hiredDevelopers.map(
        (id, developer) => MapEntry(id, developer.toDomain()),
      ),
      developerCandidates: developerCandidates
          .map((developer) => developer.toDomain())
          .toList(growable: false),
      developerCandidateGeneration: developerCandidateGeneration,
      ownedWelfareItemIds: ownedWelfareItemIds,
      activeWelfareItemIds: activeWelfareItemIds,
      welfareShutdownPriorities: welfareShutdownPriorities,
      welfareAutoDisableNotificationsEnabled:
          welfareAutoDisableNotificationsEnabled,
      ownedEquipmentItemIds: ownedEquipmentItemIds,
      activeEquipmentItemIds: activeEquipmentItemIds,
      equipmentLevels: equipmentLevels,
      activeIncentives: activeIncentives,
      pendingActiveEvent: pendingActiveEvent,
      activeEvents: activeEvents,
      activePlayStats: activePlayStats,
      gameLogs: gameLogs,
      payrollPriorities: payrollPriorities,
      payrollDebts: payrollDebts,
      payrollAccrualRemainders: payrollAccrualRemainders,
      payrollDebtReductionRemainders: payrollDebtReductionRemainders,
      payrollDebtAllocationCredits: payrollDebtAllocationCredits,
    );
  }
}

int _readInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('"$key"는 정수여야 합니다.');
  }
  return value;
}

int _readOptionalInt(
  Map<String, Object?> json,
  String key, {
  required int defaultValue,
}) {
  if (!json.containsKey(key)) {
    return defaultValue;
  }
  return _readInt(json, key);
}

bool _readOptionalBool(
  Map<String, Object?> json,
  String key, {
  required bool defaultValue,
}) {
  if (!json.containsKey(key)) {
    return defaultValue;
  }
  final value = json[key];
  if (value is! bool) {
    throw FormatException('"$key"는 bool이어야 합니다.');
  }
  return value;
}

String? _readNullableString(Map<String, Object?> json, String key) {
  if (!json.containsKey(key)) {
    throw FormatException('필수 필드 "$key"가 없습니다.');
  }
  final value = json[key];
  if (value != null && value is! String) {
    throw FormatException('"$key"는 문자열 또는 null이어야 합니다.');
  }
  return value as String?;
}

Map<String, int> _readIntMap(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, int>{};
  for (final entry in value.entries) {
    final count = entry.value;
    if (count is! int) {
      throw FormatException('"$key.${entry.key}"는 정수여야 합니다.');
    }
    result[entry.key] = count;
  }
  return Map.unmodifiable(result);
}

Map<String, int> _readOptionalIntMap(Map<String, Object?> json, String key) {
  if (!json.containsKey(key)) {
    return const {};
  }
  return _readIntMap(json, key);
}

Map<String, ActiveIncentive> _readOptionalActiveIncentives(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final raw = _readIntMap(json, key);
  final result = <String, ActiveIncentive>{};
  for (final entry in raw.entries) {
    if (entry.value <= 0) {
      continue;
    }
    result[entry.key] = ActiveIncentive(
      id: entry.key,
      remainingSeconds: entry.value,
    );
  }
  return Map.unmodifiable(result);
}

PendingActiveEvent? _readOptionalPendingActiveEvent(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체 또는 null이어야 합니다.');
  }
  return PendingActiveEvent(
    definitionId: _readStringValue(value, 'definitionId', context: key),
    createdAt: _readDateTime(value, 'createdAt'),
    expiresAt: _readDateTime(value, 'expiresAt'),
  );
}

Map<String, ActiveEvent> _readOptionalActiveEvents(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, ActiveEvent>{};
  for (final entry in value.entries) {
    final rawEvent = entry.value;
    if (rawEvent is! Map<String, Object?>) {
      throw FormatException('"$key.${entry.key}"는 객체여야 합니다.');
    }
    final event = ActiveEvent(
      definitionId: _readStringValue(
        rawEvent,
        'definitionId',
        context: '$key.${entry.key}',
      ),
      startedAt: _readDateTime(rawEvent, 'startedAt'),
      endsAt: _readDateTime(rawEvent, 'endsAt'),
    );
    if (event.definitionId != entry.key) {
      throw FormatException('"$key.${entry.key}"의 key와 이벤트 ID가 일치해야 합니다.');
    }
    result[entry.key] = event;
  }
  return Map.unmodifiable(result);
}

ActivePlayStats _readOptionalActivePlayStats(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const ActivePlayStats();
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }
  // 이전 형식(recentClickCount/lastClickedAt)은 30초짜리 일시 데이터라 변환하지 않고 비운다.
  final rawTimes = value['recentClickTimes'];
  if (rawTimes == null) {
    return const ActivePlayStats();
  }
  if (rawTimes is! List<Object?>) {
    throw const FormatException('"recentClickTimes"는 배열이어야 합니다.');
  }
  final times = rawTimes
      .map(
        (raw) => _readDateTime({'recentClickTimes': raw}, 'recentClickTimes'),
      )
      .toList();
  final overflow = times.length - activePlayRequiredClicks;
  return ActivePlayStats(
    recentClickTimes: List.unmodifiable(
      overflow > 0 ? times.sublist(overflow) : times,
    ),
  );
}

List<GameLogEntry> _readOptionalGameLogs(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const [];
  }
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('"$key"는 배열이어야 합니다.');
  }

  final result = <GameLogEntry>[];
  for (var index = 0; index < value.length; index += 1) {
    final rawLog = value[index];
    if (rawLog is! Map<String, Object?>) {
      throw FormatException('"$key[$index]"는 객체여야 합니다.');
    }
    final rawCategory = rawLog['category'];
    if (rawCategory is! String) {
      throw FormatException('"$key[$index].category"는 문자열이어야 합니다.');
    }
    result.add(
      GameLogEntry(
        id: _readStringValue(rawLog, 'id', context: '$key[$index]'),
        category: GameLogCategory.values.firstWhere(
          (category) => category.name == rawCategory,
          orElse: () => throw FormatException(
            '"$key[$index].category"의 로그 카테고리가 올바르지 않습니다: $rawCategory',
          ),
        ),
        title: _readStringValue(rawLog, 'title', context: '$key[$index]'),
        message: _readStringValue(rawLog, 'message', context: '$key[$index]'),
        createdAt: _readDateTime(rawLog, 'createdAt'),
      ),
    );
  }
  return List.unmodifiable(result);
}

String _readStringValue(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('"$context.$key"는 비어 있지 않은 문자열이어야 합니다.');
  }
  return value;
}

Set<String> _readOptionalStringSet(Map<String, Object?> json, String key) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('"$key"는 배열이어야 합니다.');
  }

  final result = <String>{};
  for (final item in value) {
    if (item is! String) {
      throw FormatException('"$key"의 항목은 문자열이어야 합니다.');
    }
    result.add(item);
  }
  return Set.unmodifiable(result);
}

Map<String, DeveloperDto> _readOptionalDeveloperMap(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, DeveloperDto>{};
  for (final entry in value.entries) {
    final rawDeveloper = entry.value;
    if (rawDeveloper is! Map<String, Object?>) {
      throw FormatException('"$key.${entry.key}"는 객체여야 합니다.');
    }
    final developer = DeveloperDto.fromJson(rawDeveloper);
    if (developer.id != entry.key) {
      throw FormatException('"$key.${entry.key}"의 key와 개발자 ID가 일치해야 합니다.');
    }
    result[entry.key] = developer;
  }
  return Map.unmodifiable(result);
}

List<DeveloperDto> _readOptionalDeveloperList(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const [];
  }
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('"$key"는 배열이어야 합니다.');
  }

  final result = <DeveloperDto>[];
  for (var index = 0; index < value.length; index += 1) {
    final rawDeveloper = value[index];
    if (rawDeveloper is! Map<String, Object?>) {
      throw FormatException('"$key[$index]"는 객체여야 합니다.');
    }
    result.add(DeveloperDto.fromJson(rawDeveloper));
  }
  return List.unmodifiable(result);
}

Map<String, PayrollPriority> _readOptionalPayrollPriorities(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, PayrollPriority>{};
  for (final entry in value.entries) {
    final rawPriority = entry.value;
    if (rawPriority is! String) {
      throw FormatException('"$key.${entry.key}"는 문자열이어야 합니다.');
    }
    result[entry.key] = PayrollPriority.values.firstWhere(
      (priority) => priority.name == rawPriority,
      orElse: () => throw FormatException(
        '"$key.${entry.key}"의 체불 우선순위가 올바르지 않습니다: $rawPriority',
      ),
    );
  }
  return Map.unmodifiable(result);
}

Map<String, WelfareShutdownPriority> _readOptionalWelfareShutdownPriorities(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, WelfareShutdownPriority>{};
  for (final entry in value.entries) {
    final rawPriority = entry.value;
    if (rawPriority is! String) {
      throw FormatException('"$key.${entry.key}"는 문자열이어야 합니다.');
    }
    result[entry.key] = WelfareShutdownPriority.values.firstWhere(
      (priority) => priority.name == rawPriority,
      orElse: () => throw FormatException(
        '"$key.${entry.key}"의 복지 비활성화 우선순위가 올바르지 않습니다: $rawPriority',
      ),
    );
  }
  return Map.unmodifiable(result);
}

Map<String, PayrollDebtState> _readOptionalPayrollDebts(
  Map<String, Object?> json,
  String key,
) {
  if (!json.containsKey(key)) {
    return const {};
  }
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key"는 객체여야 합니다.');
  }

  final result = <String, PayrollDebtState>{};
  for (final entry in value.entries) {
    final rawDebt = entry.value;
    if (rawDebt is! Map<String, Object?>) {
      throw FormatException('"$key.${entry.key}"는 객체여야 합니다.');
    }
    result[entry.key] = PayrollDebtState(
      unpaidAmount: _readInt(rawDebt, 'unpaidAmount'),
      resignationCountdownSeconds: _readOptionalInt(
        rawDebt,
        'resignationCountdownSeconds',
        defaultValue: 0,
      ),
    );
  }
  return Map.unmodifiable(result);
}

DateTime _readDateTime(Map<String, Object?> json, String key) {
  final raw = json[key];
  if (raw is! String) {
    throw FormatException('"$key"는 ISO 8601 문자열이어야 합니다.');
  }
  final value = DateTime.tryParse(raw);
  if (value == null) {
    throw FormatException('"$key"의 날짜 형식이 올바르지 않습니다.');
  }
  return value.toUtc();
}
