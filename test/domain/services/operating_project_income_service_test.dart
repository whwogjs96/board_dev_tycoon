import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/operating_project_income_service.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OperatingProjectIncomeService', () {
    test('운영 중인 개발 프로젝트 수익을 돈에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          welfareScore: 10,
          runningProductCounts: const {'todo_saas': 2, 'bug_tracker': 1},
          hiredDeveloperIds: const {'senior_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.income, 90);
      expect(context.session.currentState.money, 190);

      context.dispose();
    });

    test('운영 프로젝트가 없으면 수익을 반영하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 100));

      final result = await context.service.tick();

      expect(result.didApplyIncome, false);
      expect(context.session.currentState.money, 100);

      context.dispose();
    });

    test('프로젝트 데이터에 없는 운영 ID는 무시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          runningProductCounts: const {'unknown': 3, 'todo_saas': 1},
          hiredDeveloperIds: const {'senior_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.income, 25);
      expect(context.session.currentState.money, 125);

      context.dispose();
    });

    test('유지 코드가 부족하면 운영 수익을 비율대로 줄인다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          runningProductCounts: const {'todo_saas': 1},
          hiredDeveloperIds: const {'junior_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.income, 10);
      expect(context.session.currentState.money, 110);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final projectRepository = _FakeProjectRepository(_projects);
    service = OperatingProjectIncomeService(
      session,
      ProductionFlowCalculator(
        _FakeDeveloperRepository(_developers),
        projectRepository,
        const _FakeWelfareRepository([]),
        const _FakeEquipmentRepository([]),
        const _FakeActiveEventRepository([]),
        const NoDeveloperTraitEffectCalculator(),
      ),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final OperatingProjectIncomeService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

final _projects = <ProductProject>[
  ProductProject(
    id: 'todo_saas',
    name: '할 일 관리 SaaS',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 1500,
    incomePerSecond: 25,
    maintenanceCodePerSecond: 25,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
  ProductProject(
    id: 'bug_tracker',
    name: '버그 트래커',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 1800,
    incomePerSecond: 40,
    maintenanceCodePerSecond: 30,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
];

final _developers = <Developer>[
  Developer(
    id: 'senior_dev',
    name: '박민준',
    grade: DeveloperGrade.b,
    parts: const {DeveloperPart.web, DeveloperPart.server},
    codePerSecond: 100,
    salary: 300,
    stress: 10,
    hireCost: 1000,
  ),
  Developer(
    id: 'junior_dev',
    name: '이서연',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 10,
    salary: 120,
    stress: 0,
    hireCost: 300,
  ),
];

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<Developer?> getDeveloperById(String id) async {
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    return developers;
  }
}

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects);

  final List<ProductProject> projects;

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
    return const [];
  }

  @override
  Future<List<ProductProject>> getProductProjects() async {
    return projects;
  }
}

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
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
