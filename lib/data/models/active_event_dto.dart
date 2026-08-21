import '../../domain/models/active_event_definition.dart';
import '../../domain/models/active_event_effect.dart';

final class ActiveEventCatalogDto {
  const ActiveEventCatalogDto({
    required this.schemaVersion,
    required this.events,
  });

  factory ActiveEventCatalogDto.fromJson(Map<String, Object?> json) {
    final schemaVersion = _readInt(json, 'schemaVersion', context: 'events');
    if (schemaVersion != 1) {
      throw FormatException('지원하지 않는 이벤트 스키마 버전입니다: $schemaVersion');
    }

    final rawEvents = json['events'];
    if (rawEvents is! List<Object?>) {
      throw const FormatException('[events] "events"는 배열이어야 합니다.');
    }

    return ActiveEventCatalogDto(
      schemaVersion: schemaVersion,
      events: List.unmodifiable(
        rawEvents.indexed.map((entry) {
          final (index, value) = entry;
          if (value is! Map<String, Object?>) {
            throw FormatException('[events] events[$index]는 객체여야 합니다.');
          }
          return ActiveEventDefinitionDto.fromJson(value);
        }),
      ),
    );
  }

  final int schemaVersion;
  final List<ActiveEventDefinitionDto> events;
}

final class ActiveEventDefinitionDto {
  const ActiveEventDefinitionDto({
    required this.id,
    required this.name,
    required this.description,
    required this.trigger,
    required this.acceptLimitSeconds,
    required this.durationSeconds,
    required this.weight,
    required this.effects,
  });

  factory ActiveEventDefinitionDto.fromJson(Map<String, Object?> json) {
    final id = _readString(json, 'id', context: 'event');
    return ActiveEventDefinitionDto(
      id: id,
      name: _readString(json, 'name', context: id),
      description: _readString(json, 'description', context: id),
      trigger: _readTrigger(json, 'trigger', context: id),
      acceptLimitSeconds: _readPositiveInt(
        json,
        'acceptLimitSeconds',
        context: id,
      ),
      durationSeconds: _readPositiveInt(json, 'durationSeconds', context: id),
      weight: _readPositiveInt(json, 'weight', context: id),
      effects: _readEffectList(json, 'effects', context: id),
    );
  }

  final String id;
  final String name;
  final String description;
  final ActiveEventTrigger trigger;
  final int acceptLimitSeconds;
  final int durationSeconds;
  final int weight;
  final List<ActiveEventEffectDto> effects;

  ActiveEventDefinition toDomain() {
    return ActiveEventDefinition(
      id: id,
      name: name,
      description: description,
      trigger: trigger,
      acceptLimit: Duration(seconds: acceptLimitSeconds),
      duration: Duration(seconds: durationSeconds),
      weight: weight,
      effects: effects
          .map((effect) => effect.toDomain())
          .toList(growable: false),
    );
  }
}

final class ActiveEventEffectDto {
  const ActiveEventEffectDto({required this.type, required this.value});

  factory ActiveEventEffectDto.fromJson(
    Map<String, Object?> json,
    String context,
  ) {
    return ActiveEventEffectDto(
      type: _readEffectType(json, 'type', context: context),
      value: _readInt(json, 'value', context: context),
    );
  }

  final ActiveEventEffectType type;
  final int value;

  ActiveEventEffect toDomain() {
    return ActiveEventEffect(type: type, value: value);
  }
}

String _readString(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('[$context] "$key"는 비어 있지 않은 문자열이어야 합니다.');
  }
  return value;
}

int _readInt(Map<String, Object?> json, String key, {required String context}) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('[$context] "$key"는 정수여야 합니다.');
  }
  return value;
}

int _readPositiveInt(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = _readInt(json, key, context: context);
  if (value <= 0) {
    throw FormatException('[$context] "$key"는 0보다 커야 합니다.');
  }
  return value;
}

ActiveEventTrigger _readTrigger(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = _readString(json, key, context: context);
  return switch (value) {
    'always' => ActiveEventTrigger.always,
    'recentClicks' => ActiveEventTrigger.recentClicks,
    'projectInProgress' => ActiveEventTrigger.projectInProgress,
    _ => throw FormatException('[$context] 지원하지 않는 이벤트 트리거입니다: $value'),
  };
}

List<ActiveEventEffectDto> _readEffectList(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = json[key];
  if (value is! List<Object?> || value.isEmpty) {
    throw FormatException('[$context] "$key"는 비어 있지 않은 배열이어야 합니다.');
  }

  return List.unmodifiable(
    value.indexed.map((entry) {
      final (index, item) = entry;
      if (item is! Map<String, Object?>) {
        throw FormatException('[$context] $key[$index]는 객체여야 합니다.');
      }
      return ActiveEventEffectDto.fromJson(item, '$context.$key[$index]');
    }),
  );
}

ActiveEventEffectType _readEffectType(
  Map<String, Object?> json,
  String key, {
  required String context,
}) {
  final value = _readString(json, key, context: context);
  return switch (value) {
    'clickCodePercent' => ActiveEventEffectType.clickCodePercent,
    'developerCodePercent' => ActiveEventEffectType.developerCodePercent,
    _ => throw FormatException('[$context] 지원하지 않는 이벤트 효과 타입입니다: $value'),
  };
}
