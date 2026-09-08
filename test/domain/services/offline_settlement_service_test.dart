import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/active_incentive.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/auto_code_production_service.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/economy_expense_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/offline_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_expense_service.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfflineSettlementService', () {
    test('오프라인 정산은 최대 12시간까지만 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(),
        now: DateTime.utc(2026, 7, 28, 12),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 27, 12),
      );

      expect(result.elapsed, const Duration(hours: 24));
      expect(result.appliedElapsed, const Duration(hours: 12));
      expect(result.wasCapped, isTrue);

      context.dispose();
    });

    test('복귀 시 자동 코드와 급여를 경과 시간만큼 정산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 80},
          hiredDeveloperIds: const {'web_dev'},
        ),
        now: DateTime.utc(2026, 7, 28, 12, 0, 10),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.appliedElapsed, const Duration(seconds: 10));
      expect(result.producedCode, 50);
      expect(result.appliedCode, 20);
      expect(result.completedProject, isTrue);
      expect(result.payrollExpense, 10);
      expect(result.payrollPaid, 10);
      expect(context.session.currentState.activeProjectId, isNull);
      expect(context.session.currentState.money, 390);
      expect(
        context.session.currentState.outsourceCompletionCount('landing_page'),
        1,
      );

      context.dispose();
    });

    test('복귀 시 남은 인센티브 시간까지만 생산 보너스를 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 80},
          hiredDeveloperIds: const {'web_dev'},
          activeIncentives: {
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 5,
            ),
          },
        ),
        now: DateTime.utc(2026, 7, 28, 12, 0, 10),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.producedCode, 60);
      expect(result.appliedCode, 20);
      expect(result.completedProject, isTrue);
      expect(context.session.currentState.activeIncentives, isEmpty);

      context.dispose();
    });

    test('저장 시각이 없거나 미래면 정산하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 100),
        now: DateTime.utc(2026, 7, 28, 12),
      );

      final noSave = await context.service.settleFrom(null);
      final futureSave = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12, 0, 1),
      );

      expect(noSave.didSettle, isFalse);
      expect(futureSave.didSettle, isFalse);
      expect(context.session.currentState.money, 100);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    required DateTime now,
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final developerRepository = _FakeDeveloperRepository(_developers);
    final projectRepository = _FakeProjectRepository(_projects);
    final writeCodeUseCase = WriteCodeUseCase(projectRepository, session);
    final autoCodeProductionService = AutoCodeProductionService(
      session,
      writeCodeUseCase,
      productionFlowCalculator: ProductionFlowCalculator(
        developerRepository,
        projectRepository,
        const _FakeWelfareRepository([]),
        const _FakeEquipmentRepository([]),
        const _FakeActiveEventRepository([]),
        const NoDeveloperTraitEffectCalculator(),
      ),
    );
    final payrollExpenseService = PayrollExpenseService(
      session,
      developerRepository,
    );
    final welfareExpenseService = WelfareExpenseService(
      session,
      const _FakeWelfareRepository([]),
    );
    service = OfflineSettlementService(
      autoCodeProductionService,
      EconomyExpenseSettlementService(
        payrollExpenseService,
        welfareExpenseService,
      ),
      now: () => now,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final OfflineSettlementService service;

  void dispose() {
    session.dispose();
  }
}

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 5,
    salary: 60,
    stress: 0,
    hireCost: 100,
  ),
];

final _projects = <Project>[
  OutsourceProject(
    id: 'landing_page',
    name: '랜딩 페이지 제작',
    description: '',
    grade: ProjectGrade.d,
    requiredCode: 100,
    difficulty: ProjectDifficulty.beginner,
    rewardMoney: 300,
  ),
];

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    return developers;
  }

  @override
  Future<Developer?> getDeveloperById(String id) async {
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }
}

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects);

  final List<Project> projects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async {
    return projects;
  }

  @override
  Future<Project?> getProjectById(String id) async {
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async {
    return projects.whereType<OutsourceProject>().toList(growable: false);
  }

  @override
  Future<List<ProductProject>> getProductProjects() async {
    return projects.whereType<ProductProject>().toList(growable: false);
  }
}

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
  }

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}

final class _FakeEquipmentRepository implements EquipmentRepository {
  const _FakeEquipmentRepository(this.items);

  final List<EquipmentItem> items;

  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async {
    return items;
  }
}

final class _FakeActiveEventRepository implements ActiveEventRepository {
  const _FakeActiveEventRepository(this.events);

  final List<ActiveEventDefinition> events;

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }
    return null;
  }

  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async {
    return events;
  }
}
