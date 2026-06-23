import '../../domain/models/game_session_state.dart';

class GameSaveDto {
  GameSaveDto({
    required this.schemaVersion,
    required this.money,
    required this.activeProjectId,
    required Map<String, int> projectProgress,
    required Map<String, int> outsourceCompletionCounts,
    required Map<String, int> runningProductCounts,
    required this.lastSavedAt,
  }) : projectProgress = Map.unmodifiable(projectProgress),
       outsourceCompletionCounts = Map.unmodifiable(outsourceCompletionCounts),
       runningProductCounts = Map.unmodifiable(runningProductCounts) {
    if (schemaVersion != currentSchemaVersion) {
      throw FormatException('지원하지 않는 저장 버전입니다: $schemaVersion');
    }
    GameSessionState(
      money: money,
      activeProjectId: activeProjectId,
      projectProgress: this.projectProgress,
      outsourceCompletionCounts: this.outsourceCompletionCounts,
      runningProductCounts: this.runningProductCounts,
    );
  }

  factory GameSaveDto.fromDomain(
    GameSessionState state, {
    required DateTime savedAt,
  }) {
    return GameSaveDto(
      schemaVersion: currentSchemaVersion,
      money: state.money,
      activeProjectId: state.activeProjectId,
      projectProgress: state.projectProgress,
      outsourceCompletionCounts: state.outsourceCompletionCounts,
      runningProductCounts: state.runningProductCounts,
      lastSavedAt: savedAt.toUtc(),
    );
  }

  factory GameSaveDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion');
    return GameSaveDto(
      schemaVersion: schemaVersion,
      money: _readInt(json, 'money'),
      activeProjectId: _readNullableString(json, 'activeProjectId'),
      projectProgress: _readIntMap(json, 'projectProgress'),
      outsourceCompletionCounts: _readIntMap(json, 'outsourceCompletionCounts'),
      runningProductCounts: _readIntMap(json, 'runningProductCounts'),
      lastSavedAt: _readDateTime(json, 'lastSavedAt'),
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final int money;
  final String? activeProjectId;
  final Map<String, int> projectProgress;
  final Map<String, int> outsourceCompletionCounts;
  final Map<String, int> runningProductCounts;
  final DateTime lastSavedAt;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'money': money,
      'activeProjectId': activeProjectId,
      'projectProgress': projectProgress,
      'outsourceCompletionCounts': outsourceCompletionCounts,
      'runningProductCounts': runningProductCounts,
      'lastSavedAt': lastSavedAt.toUtc().toIso8601String(),
    };
  }

  GameSessionState toDomain() {
    return GameSessionState(
      money: money,
      activeProjectId: activeProjectId,
      projectProgress: projectProgress,
      outsourceCompletionCounts: outsourceCompletionCounts,
      runningProductCounts: runningProductCounts,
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
