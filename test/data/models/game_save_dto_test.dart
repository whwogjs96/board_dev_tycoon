import 'dart:convert';

import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameSaveDto', () {
    test('GameSessionState를 JSON으로 변환하고 다시 복원한다', () {
      final state = GameSessionState(
        money: 1250,
        activeProjectId: 'landing_page',
        projectProgress: const {'landing_page': 42},
        outsourceCompletionCounts: const {'landing_page': 3},
        runningProductCounts: const {'todo_saas': 2},
      );
      final savedAt = DateTime.utc(2026, 6, 23, 12, 30);

      final dto = GameSaveDto.fromDomain(state, savedAt: savedAt);
      final encoded = jsonEncode(dto.toJson());
      final decoded = jsonDecode(encoded) as Map<String, Object?>;
      final restoredDto = GameSaveDto.fromJson(decoded);
      final restoredState = restoredDto.toDomain();

      expect(restoredDto.schemaVersion, GameSaveDto.currentSchemaVersion);
      expect(restoredDto.lastSavedAt, savedAt);
      expect(restoredState.money, 1250);
      expect(restoredState.activeProjectId, 'landing_page');
      expect(restoredState.progressFor('landing_page'), 42);
      expect(restoredState.outsourceCompletionCount('landing_page'), 3);
      expect(restoredState.runningProductCount('todo_saas'), 2);
    });

    test('활성 프로젝트가 없는 상태를 복원한다', () {
      final dto = GameSaveDto.fromDomain(
        GameSessionState(),
        savedAt: DateTime.utc(2026, 6, 23),
      );

      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.activeProjectId, isNull);
      expect(restored.money, 0);
    });

    test('지원하지 않는 스키마 버전을 거부한다', () {
      final json = _validJson()..['schemaVersion'] = 999;

      expect(() => GameSaveDto.fromJson(json), throwsFormatException);
    });

    test('필수 필드가 없거나 타입이 잘못되면 거부한다', () {
      final missingMoney = _validJson()..remove('money');
      final invalidProgress = _validJson()
        ..['projectProgress'] = {'landing_page': '42'};

      expect(() => GameSaveDto.fromJson(missingMoney), throwsFormatException);
      expect(
        () => GameSaveDto.fromJson(invalidProgress),
        throwsFormatException,
      );
    });

    test('음수 재화와 잘못된 개수를 거부한다', () {
      final negativeMoney = _validJson()..['money'] = -1;
      final invalidCount = _validJson()
        ..['runningProductCounts'] = {'todo_saas': 0};

      expect(() => GameSaveDto.fromJson(negativeMoney), throwsArgumentError);
      expect(() => GameSaveDto.fromJson(invalidCount), throwsArgumentError);
    });

    test('DTO의 Map은 원본 Map 변경에 영향받지 않는다', () {
      final progress = <String, int>{'landing_page': 10};
      final dto = GameSaveDto(
        schemaVersion: GameSaveDto.currentSchemaVersion,
        money: 0,
        activeProjectId: 'landing_page',
        projectProgress: progress,
        outsourceCompletionCounts: const {},
        runningProductCounts: const {},
        lastSavedAt: DateTime.utc(2026, 6, 23),
      );

      progress['landing_page'] = 99;

      expect(dto.projectProgress['landing_page'], 10);
      expect(
        () => dto.projectProgress['landing_page'] = 20,
        throwsUnsupportedError,
      );
    });
  });
}

Map<String, Object?> _validJson() {
  return {
    'schemaVersion': 1,
    'money': 300,
    'activeProjectId': 'landing_page',
    'projectProgress': <String, Object?>{'landing_page': 42},
    'outsourceCompletionCounts': <String, Object?>{'landing_page': 1},
    'runningProductCounts': <String, Object?>{},
    'lastSavedAt': '2026-06-23T12:00:00.000Z',
  };
}
