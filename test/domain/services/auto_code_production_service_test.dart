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
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/auto_code_production_service.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AutoCodeProductionService', () {
    test('고용 개발자 생산량을 현재 프로젝트 진행도에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 12);
      expect(result.appliedCode, 12);
      expect(context.session.currentState.progressFor('landing_page'), 12);

      context.dispose();
    });

    test('운영 프로젝트 유지 코드를 먼저 배정하고 남은 코드를 진행도에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          runningProductCounts: const {'todo_saas': 1},
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 12);
      expect(result.maintenanceRequiredCode, 5);
      expect(result.maintainedCode, 5);
      expect(result.maintenanceShortageCode, 0);
      expect(result.operatingIncome, 25);
      expect(result.appliedCode, 7);
      expect(context.session.currentState.progressFor('landing_page'), 7);
      expect(context.session.currentState.money, 125);

      context.dispose();
    });

    test('유지 코드가 부족하면 운영 수익이 비율대로 줄고 진행도에는 코드가 남지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          runningProductCounts: const {'bug_tracker': 1},
          hiredDeveloperIds: const {'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 5);
      expect(result.maintenanceRequiredCode, 10);
      expect(result.maintainedCode, 5);
      expect(result.maintenanceShortageCode, 5);
      expect(result.operatingIncome, 20);
      expect(result.appliedCode, 0);
      expect(context.session.currentState.progressFor('landing_page'), 0);
      expect(context.session.currentState.money, 120);

      context.dispose();
    });

    test('생성형 고용 개발자 스냅샷의 생산량도 반영한다', () async {
      final generatedDeveloper = Developer(
        id: 'candidate_web',
        name: '한서연',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 9,
        salary: 150,
        stress: 4,
        hireCost: 300,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          welfareScore: 10,
          activeProjectId: 'landing_page',
          hiredDevelopers: {generatedDeveloper.id: generatedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 9);
      expect(context.session.currentState.progressFor('landing_page'), 9);

      context.dispose();
    });

    test('활성 복지의 개발자 코드 생산량 보너스를 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
          ownedWelfareItemIds: const {'team_snack'},
          activeWelfareItemIds: const {'team_snack'},
        ),
        welfareItems: [_teamSnack],
      );

      final result = await context.service.tick();

      expect(result.producedCode, 24);
      expect(result.appliedCode, 24);
      expect(context.session.currentState.progressFor('landing_page'), 24);

      context.dispose();
    });

    test('활성 인센티브의 개발자 코드 생산량 보너스를 반영하고 시간을 차감한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
          activeIncentives: {
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 5,
            ),
          },
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 18);
      expect(result.appliedCode, 18);
      expect(
        context
            .session
            .currentState
            .activeIncentives['sprint_bonus']
            ?.remainingSeconds,
        4,
      );

      context.dispose();
    });

    test('장시간 정산은 인센티브 만료 전후의 생산량을 나누어 계산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
          activeIncentives: {
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 5,
            ),
          },
        ),
      );
      final revision = context.session.revision;

      final result = await context.service.settle(const Duration(seconds: 10));

      expect(result.producedCode, 150);
      expect(context.session.currentState.activeIncentives, isEmpty);
      expect(context.session.revision, revision + 1);

      context.dispose();
    });

    test('서로 다른 인센티브 만료 시점마다 생산 흐름을 다시 계산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
          activeIncentives: {
            'release_push': ActiveIncentive(
              id: 'release_push',
              remainingSeconds: 3,
            ),
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 5,
            ),
          },
        ),
      );

      final result = await context.service.settle(const Duration(seconds: 10));

      expect(result.producedCode, 168);
      expect(context.session.currentState.activeIncentives, isEmpty);

      context.dispose();
    });

    test('개발자가 없어도 정산 시간만큼 인센티브가 만료된다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeIncentives: {
            'focus_time': ActiveIncentive(
              id: 'focus_time',
              remainingSeconds: 5,
            ),
          },
        ),
      );

      final result = await context.service.settle(const Duration(seconds: 10));

      expect(result.producedCode, 0);
      expect(context.session.currentState.activeIncentives, isEmpty);

      context.dispose();
    });

    test('개발자 특성의 생산량, 유지 코드, 운영 수익 효과를 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          welfareScore: 10,
          activeProjectId: 'landing_page',
          runningProductCounts: const {'todo_saas': 1},
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
        developerTraitEffectCalculator: const _FixedDeveloperTraitCalculator(
          codeBonusPercent: 100,
          maintenanceReductionPercent: 20,
          operatingIncomePercent: 20,
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 24);
      expect(result.maintenanceRequiredCode, 4);
      expect(result.operatingIncome, 30);
      expect(result.appliedCode, 20);
      expect(context.session.currentState.money, 130);

      context.dispose();
    });

    test('복지 점수가 스트레스보다 낮은 재직자는 부족분 1점당 5%씩 생산량이 줄어든다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          welfareScore: 22,
          activeProjectId: 'landing_page',
          hiredDevelopers: {_stressedDeveloper.id: _stressedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 34);

      context.dispose();
    });

    test('복지 부족 생산량 감소는 최대 50%까지만 적용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDevelopers: {_stressedDeveloper.id: _stressedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 20);

      context.dispose();
    });

    test('복지 점수가 스트레스 이상이면 생산량을 줄이지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          welfareScore: 25,
          activeProjectId: 'landing_page',
          hiredDevelopers: {_stressedDeveloper.id: _stressedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 40);

      context.dispose();
    });

    test('자동 코드로 프로젝트를 완료할 수 있다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 95},
          hiredDeveloperIds: const {'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.completedProject, true);
      expect(result.appliedCode, 5);
      expect(context.session.currentState.activeProjectId, isNull);
      expect(context.session.currentState.money, 300);
      expect(
        context.session.currentState.outsourceCompletionCount('landing_page'),
        1,
      );

      context.dispose();
    });

    test('진행 중인 프로젝트가 없으면 코드를 생산하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(hiredDeveloperIds: const {'web_dev'}),
      );

      final result = await context.service.tick();

      expect(result.didApplyCode, false);
      expect(context.session.currentState.projectProgress, isEmpty);

      context.dispose();
    });

    test('일시정지 중에는 틱을 반영하지 않고 다시 시작할 수 있다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDeveloperIds: const {'web_dev'},
        ),
      );
      context.service.start();

      await context.service.pause();
      final pausedResult = await context.service.tick();

      expect(context.service.isRunning, isFalse);
      expect(pausedResult.producedCode, 0);
      expect(context.session.currentState.progressFor('landing_page'), 0);

      context.service.start();
      expect(context.service.isRunning, isTrue);
      await context.service.pause();
      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    List<WelfareItem> welfareItems = const [],
    List<EquipmentItem> equipmentItems = const [],
    List<ActiveEventDefinition> activeEvents = const [],
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final developerRepository = _FakeDeveloperRepository(_developers);
    final projectRepository = _FakeProjectRepository(_projects);
    service = AutoCodeProductionService(
      session,
      WriteCodeUseCase(projectRepository, session),
      productionFlowCalculator: ProductionFlowCalculator(
        developerRepository,
        projectRepository,
        _FakeWelfareRepository(welfareItems),
        _FakeEquipmentRepository(equipmentItems),
        _FakeActiveEventRepository(activeEvents),
        developerTraitEffectCalculator,
      ),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final AutoCodeProductionService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

final class _FixedDeveloperTraitCalculator
    implements DeveloperTraitEffectCalculator {
  const _FixedDeveloperTraitCalculator({
    this.codeBonusPercent = 0,
    this.maintenanceReductionPercent = 0,
    this.operatingIncomePercent = 0,
  });

  final int codeBonusPercent;
  final int maintenanceReductionPercent;
  final int operatingIncomePercent;

  @override
  Future<int> codePerSecondFor(Developer developer) async {
    return developer.codePerSecond * (100 + codeBonusPercent) ~/ 100;
  }

  @override
  Future<int> salaryFor(Developer developer) async {
    return developer.salary;
  }

  @override
  Future<int> stressFor(Developer developer) async {
    return developer.stress;
  }

  @override
  Future<int> totalClickCodePercent(Iterable<Developer> developers) async {
    return 0;
  }

  @override
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  ) async {
    return maintenanceReductionPercent;
  }

  @override
  Future<int> totalOperatingIncomePercent(
    Iterable<Developer> developers,
  ) async {
    return operatingIncomePercent;
  }
}

final _stressedDeveloper = Developer(
  id: 'stressed_dev',
  name: '최유진',
  grade: DeveloperGrade.b,
  parts: const {DeveloperPart.web},
  codePerSecond: 40,
  salary: 1000,
  stress: 25,
  hireCost: 2000,
);

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 7,
    salary: 120,
    stress: 2,
    hireCost: 200,
  ),
  Developer(
    id: 'server_dev',
    name: '이서준',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.server},
    codePerSecond: 5,
    salary: 110,
    stress: 2,
    hireCost: 180,
  ),
];

final _teamSnack = WelfareItem(
  id: 'team_snack',
  name: '간식 창고',
  description: '',
  purchaseCost: 100,
  welfareScore: 1,
  upkeepCostPerSecond: 1,
  effects: [
    WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 100),
  ],
);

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
  ProductProject(
    id: 'todo_saas',
    name: '할 일 관리 SaaS',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 500,
    incomePerSecond: 25,
    maintenanceCodePerSecond: 5,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
  ProductProject(
    id: 'bug_tracker',
    name: '버그 트래커',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 600,
    incomePerSecond: 40,
    maintenanceCodePerSecond: 10,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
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
  Future<List<OutsourceProject>> getOutsourceProjects() {
    throw UnimplementedError();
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
