import 'dart:convert';

import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_incentive.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_log_entry.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_priority.dart';
import 'package:board_dev_tycoon/domain/models/welfare_shutdown_priority.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameSaveDto', () {
    test('GameSessionState를 JSON으로 변환하고 다시 복원한다', () {
      final state = GameSessionState(
        money: 1250,
        welfareScore: 12,
        activeProjectId: 'landing_page',
        projectProgress: const {'landing_page': 42},
        outsourceCompletionCounts: const {'landing_page': 3},
        productCompletionCounts: const {'todo_saas': 5},
        runningProductCounts: const {'todo_saas': 2},
        hiredDeveloperIds: const {'kim_minjun', 'park_jihoon'},
        ownedWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
        activeWelfareItemIds: const {'coffee_machine'},
        welfareShutdownPriorities: const {
          'coffee_machine': WelfareShutdownPriority.protected,
          'monitor_upgrade': WelfareShutdownPriority.early,
        },
        welfareAutoDisableNotificationsEnabled: false,
        ownedEquipmentItemIds: const {'developer_pc'},
        activeEquipmentItemIds: const {'developer_pc'},
        equipmentLevels: const {'developer_pc': 3},
        activeIncentives: {
          'sprint_bonus': ActiveIncentive(
            id: 'sprint_bonus',
            remainingSeconds: 30,
          ),
        },
        gameLogs: [
          GameLogEntry(
            id: 'log_1',
            category: GameLogCategory.project,
            title: '랜딩 페이지 완료',
            message: '300원을 획득했습니다.',
            createdAt: DateTime.utc(2026, 7, 29, 10),
          ),
        ],
        payrollAccrualRemainders: const {'kim_minjun': 40},
        payrollDebtReductionRemainders: const {'kim_minjun': 75},
        payrollDebtAllocationCredits: const {
          'kim_minjun': -120,
          'park_jihoon': 120,
        },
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
      expect(restoredState.welfareScore, 12);
      expect(restoredState.activeProjectId, 'landing_page');
      expect(restoredState.progressFor('landing_page'), 42);
      expect(restoredState.outsourceCompletionCount('landing_page'), 3);
      expect(restoredState.productCompletionCount('todo_saas'), 5);
      expect(restoredState.runningProductCount('todo_saas'), 2);
      expect(restoredState.hiredDeveloperIds, {'kim_minjun', 'park_jihoon'});
      expect(restoredState.ownedWelfareItemIds, {
        'coffee_machine',
        'monitor_upgrade',
      });
      expect(restoredState.activeWelfareItemIds, {'coffee_machine'});
      expect(restoredState.welfareShutdownPriorities, {
        'coffee_machine': WelfareShutdownPriority.protected,
        'monitor_upgrade': WelfareShutdownPriority.early,
      });
      expect(restoredState.welfareAutoDisableNotificationsEnabled, false);
      expect(restoredState.ownedEquipmentItemIds, {'developer_pc'});
      expect(restoredState.activeEquipmentItemIds, {'developer_pc'});
      expect(restoredState.equipmentLevels, {'developer_pc': 3});
      expect(
        restoredState.activeIncentives['sprint_bonus']?.remainingSeconds,
        30,
      );
      expect(restoredState.gameLogs, hasLength(1));
      expect(restoredState.gameLogs.first.id, 'log_1');
      expect(restoredState.gameLogs.first.category, GameLogCategory.project);
      expect(restoredState.gameLogs.first.title, '랜딩 페이지 완료');
      expect(restoredState.payrollAccrualRemainders, {'kim_minjun': 40});
      expect(restoredState.payrollDebtReductionRemainders, {'kim_minjun': 75});
      expect(restoredState.payrollDebtAllocationCredits, {
        'kim_minjun': -120,
        'park_jihoon': 120,
      });
    });

    test('생성형 고용 개발자 스냅샷을 저장하고 복원한다', () {
      final generatedDeveloper = Developer(
        id: 'candidate_0_0_d_web',
        name: '최유진',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 7,
        salary: 150,
        stress: 4,
        hireCost: 300,
        traitIds: const ['low_salary'],
      );
      final state = GameSessionState(
        money: 700,
        hiredDevelopers: {generatedDeveloper.id: generatedDeveloper},
      );

      final dto = GameSaveDto.fromDomain(
        state,
        savedAt: DateTime.utc(2026, 7, 1),
      );
      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.hiredDeveloperIds, {'candidate_0_0_d_web'});
      final restoredDeveloper = restored.hiredDevelopers['candidate_0_0_d_web'];
      expect(restoredDeveloper?.name, '최유진');
      expect(restoredDeveloper?.parts, {DeveloperPart.web});
      expect(restoredDeveloper?.traitIds, ['low_salary']);
    });

    test('생성된 채용 후보 목록을 저장하고 복원한다', () {
      final candidate = Developer(
        id: 'candidate_1_0_d_web',
        name: '정하윤',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 8,
        salary: 130,
        stress: 0,
        hireCost: 350,
      );
      final state = GameSessionState(
        money: 900,
        developerCandidates: [candidate],
        developerCandidateGeneration: 2,
      );

      final dto = GameSaveDto.fromDomain(
        state,
        savedAt: DateTime.utc(2026, 7, 3),
      );
      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.developerCandidateGeneration, 2);
      expect(restored.developerCandidates, hasLength(1));
      expect(restored.developerCandidates.first.id, 'candidate_1_0_d_web');
      expect(restored.developerCandidates.first.name, '정하윤');
      expect(restored.developerCandidates.first.stress, 0);
    });

    test('체불 우선순위를 저장하고 복원한다', () {
      final state = GameSessionState(
        hiredDeveloperIds: const {'kim_minjun', 'park_jihoon'},
        payrollPriorities: const {
          'kim_minjun': PayrollPriority.protected,
          'park_jihoon': PayrollPriority.early,
        },
        payrollDebts: const {'kim_minjun': PayrollDebtState(unpaidAmount: 240)},
      );

      final dto = GameSaveDto.fromDomain(
        state,
        savedAt: DateTime.utc(2026, 7, 8),
      );
      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.payrollPriorities, {
        'kim_minjun': PayrollPriority.protected,
        'park_jihoon': PayrollPriority.early,
      });
      expect(restored.payrollDebts['kim_minjun']?.unpaidAmount, 240);
      expect(
        restored.payrollDebts['kim_minjun']?.resignationCountdownSeconds,
        0,
      );
    });

    test('활동 이벤트 상태를 저장하고 복원한다', () {
      final state = GameSessionState(
        pendingActiveEvent: PendingActiveEvent(
          definitionId: 'flow_state',
          createdAt: DateTime.utc(2026, 8, 1, 10),
          expiresAt: DateTime.utc(2026, 8, 1, 10, 0, 20),
        ),
        activeEvents: {
          'quick_sync': ActiveEvent(
            definitionId: 'quick_sync',
            startedAt: DateTime.utc(2026, 8, 1, 10, 1),
            endsAt: DateTime.utc(2026, 8, 1, 10, 2),
          ),
        },
        activePlayStats: ActivePlayStats(
          recentClickTimes: [
            DateTime.utc(2026, 8, 1, 10, 1, 4),
            DateTime.utc(2026, 8, 1, 10, 1, 5),
          ],
        ),
      );

      final dto = GameSaveDto.fromDomain(
        state,
        savedAt: DateTime.utc(2026, 8, 1, 10, 3),
      );
      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.pendingActiveEvent?.definitionId, 'flow_state');
      expect(restored.activeEvents.keys, {'quick_sync'});
      expect(
        restored.activeEvents['quick_sync']?.endsAt,
        DateTime.utc(2026, 8, 1, 10, 2),
      );
      expect(restored.activePlayStats.recentClickTimes, [
        DateTime.utc(2026, 8, 1, 10, 1, 4),
        DateTime.utc(2026, 8, 1, 10, 1, 5),
      ]);
    });

    test('활성 프로젝트가 없는 상태를 복원한다', () {
      final dto = GameSaveDto.fromDomain(
        GameSessionState(),
        savedAt: DateTime.utc(2026, 6, 23),
      );

      final restored = GameSaveDto.fromJson(dto.toJson()).toDomain();

      expect(restored.activeProjectId, isNull);
      expect(restored.money, 0);
      expect(restored.welfareScore, 0);
      expect(restored.hiredDeveloperIds, isEmpty);
    });

    test('이전 저장 데이터에 없는 고용 필드는 기본값으로 복원한다', () {
      final json = _validJson()
        ..remove('welfareScore')
        ..remove('hiredDeveloperIds')
        ..remove('developerCandidates')
        ..remove('developerCandidateGeneration')
        ..remove('ownedWelfareItemIds')
        ..remove('activeWelfareItemIds')
        ..remove('welfareShutdownPriorities')
        ..remove('welfareAutoDisableNotificationsEnabled')
        ..remove('ownedEquipmentItemIds')
        ..remove('activeEquipmentItemIds')
        ..remove('equipmentLevels')
        ..remove('activeIncentives')
        ..remove('gameLogs')
        ..remove('payrollPriorities')
        ..remove('payrollDebts')
        ..remove('payrollAccrualRemainders')
        ..remove('payrollDebtReductionRemainders')
        ..remove('payrollDebtAllocationCredits');

      final restored = GameSaveDto.fromJson(json).toDomain();

      expect(restored.welfareScore, 0);
      expect(restored.hiredDeveloperIds, isEmpty);
      expect(restored.developerCandidates, isEmpty);
      expect(restored.developerCandidateGeneration, 0);
      expect(restored.ownedWelfareItemIds, isEmpty);
      expect(restored.activeWelfareItemIds, isEmpty);
      expect(restored.welfareShutdownPriorities, isEmpty);
      expect(restored.welfareAutoDisableNotificationsEnabled, true);
      expect(restored.ownedEquipmentItemIds, isEmpty);
      expect(restored.activeEquipmentItemIds, isEmpty);
      expect(restored.equipmentLevels, isEmpty);
      expect(restored.activeIncentives, isEmpty);
      expect(restored.pendingActiveEvent, isNull);
      expect(restored.activeEvents, isEmpty);
      expect(restored.activePlayStats.recentClickTimes, isEmpty);
      expect(restored.gameLogs, isEmpty);
      expect(restored.payrollPriorities, isEmpty);
      expect(restored.payrollDebts, isEmpty);
      expect(restored.payrollAccrualRemainders, isEmpty);
      expect(restored.payrollDebtReductionRemainders, isEmpty);
      expect(restored.payrollDebtAllocationCredits, isEmpty);
    });

    test('완료 이력이 없는 이전 저장 데이터는 운영 개수를 완료 이력으로 승계한다', () {
      final json = _validJson()
        ..remove('productCompletionCounts')
        ..['runningProductCounts'] = <String, Object?>{'todo_saas': 2};

      final restored = GameSaveDto.fromJson(json).toDomain();

      expect(restored.productCompletionCount('todo_saas'), 2);
      expect(restored.runningProductCount('todo_saas'), 2);
    });

    test('새 저장 데이터의 명시적인 빈 완료 이력은 운영 개수로 덮어쓰지 않는다', () {
      final json = _validJson()
        ..['productCompletionCounts'] = <String, Object?>{}
        ..['runningProductCounts'] = <String, Object?>{'todo_saas': 2};

      final restored = GameSaveDto.fromJson(json).toDomain();

      expect(restored.productCompletionCounts, isEmpty);
      expect(restored.runningProductCount('todo_saas'), 2);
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
      final invalidHiredDevelopers = _validJson()
        ..['hiredDeveloperIds'] = <Object?>[42];
      final invalidActiveWelfare = _validJson()
        ..['activeWelfareItemIds'] = <Object?>['coffee_machine'];
      final invalidWelfareShutdownPriority = _validJson()
        ..['welfareShutdownPriorities'] = <String, Object?>{
          'coffee_machine': 'first',
        };
      final unownedWelfareShutdownPriority = _validJson()
        ..['welfareShutdownPriorities'] = <String, Object?>{
          'coffee_machine': 'early',
        };

      expect(() => GameSaveDto.fromJson(negativeMoney), throwsArgumentError);
      expect(() => GameSaveDto.fromJson(invalidCount), throwsArgumentError);
      expect(
        () => GameSaveDto.fromJson(invalidHiredDevelopers),
        throwsFormatException,
      );
      expect(
        () => GameSaveDto.fromJson(invalidActiveWelfare),
        throwsArgumentError,
      );
      expect(
        () => GameSaveDto.fromJson(invalidWelfareShutdownPriority),
        throwsFormatException,
      );
      expect(
        () => GameSaveDto.fromJson(unownedWelfareShutdownPriority),
        throwsArgumentError,
      );
    });

    test('DTO의 Map은 원본 Map 변경에 영향받지 않는다', () {
      final progress = <String, int>{'landing_page': 10};
      final dto = GameSaveDto(
        schemaVersion: GameSaveDto.currentSchemaVersion,
        money: 0,
        welfareScore: 0,
        activeProjectId: 'landing_page',
        projectProgress: progress,
        outsourceCompletionCounts: const {},
        productCompletionCounts: const {},
        runningProductCounts: const {},
        hiredDeveloperIds: const {},
        ownedWelfareItemIds: const {'coffee_machine'},
        activeWelfareItemIds: const {'coffee_machine'},
        welfareShutdownPriorities: const {
          'coffee_machine': WelfareShutdownPriority.protected,
        },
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
    'welfareScore': 0,
    'activeProjectId': 'landing_page',
    'projectProgress': <String, Object?>{'landing_page': 42},
    'outsourceCompletionCounts': <String, Object?>{'landing_page': 1},
    'productCompletionCounts': <String, Object?>{},
    'runningProductCounts': <String, Object?>{},
    'hiredDeveloperIds': <Object?>['kim_minjun'],
    'developerCandidates': <Object?>[],
    'developerCandidateGeneration': 0,
    'ownedWelfareItemIds': <Object?>[],
    'activeWelfareItemIds': <Object?>[],
    'welfareShutdownPriorities': <String, Object?>{},
    'welfareAutoDisableNotificationsEnabled': true,
    'ownedEquipmentItemIds': <Object?>[],
    'activeEquipmentItemIds': <Object?>[],
    'equipmentLevels': <String, Object?>{},
    'activeIncentives': <String, Object?>{},
    'gameLogs': <Object?>[],
    'payrollPriorities': <String, Object?>{},
    'payrollDebts': <String, Object?>{},
    'payrollAccrualRemainders': <String, Object?>{},
    'payrollDebtReductionRemainders': <String, Object?>{},
    'payrollDebtAllocationCredits': <String, Object?>{},
    'lastSavedAt': '2026-06-23T12:00:00.000Z',
  };
}
