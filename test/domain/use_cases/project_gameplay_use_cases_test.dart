import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/use_cases/start_project_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/terminate_operating_project_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StartProjectUseCase', () {
    test('초급 외주를 직원 없이 시작한다', () async {
      final context = _TestContext();

      final result = await context.startProject.execute('landing_page');

      expect(result.status, StartProjectStatus.started);
      expect(context.session.currentState.activeProjectId, 'landing_page');
      expect(context.session.currentState.progressFor('landing_page'), 0);

      context.dispose();
    });

    test('개발자가 필요한 프로젝트는 시작하지 못한다', () async {
      final context = _TestContext();

      final outsourceResult = await context.startProject.execute('web_server');
      final productResult = await context.startProject.execute('todo_saas');

      expect(outsourceResult.status, StartProjectStatus.requiresDevelopers);
      expect(productResult.status, StartProjectStatus.requiresDevelopers);
      expect(context.session.currentState.activeProjectId, isNull);

      context.dispose();
    });

    test('고용된 개발자 파트가 조건을 만족하면 프로젝트를 시작한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
      );

      final outsourceResult = await context.startProject.execute('web_server');
      expect(outsourceResult.status, StartProjectStatus.started);
      expect(context.session.currentState.activeProjectId, 'web_server');

      context.session.save(
        context.session.currentState.copyWith(activeProjectId: null),
      );
      final productResult = await context.startProject.execute('todo_saas');
      expect(productResult.status, StartProjectStatus.started);
      expect(context.session.currentState.activeProjectId, 'todo_saas');

      context.dispose();
    });

    test('생성형 고용 개발자 스냅샷으로 프로젝트 조건을 만족한다', () async {
      final generatedWeb = Developer(
        id: 'candidate_web',
        name: '한서연',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 8,
        salary: 150,
        stress: 4,
        hireCost: 300,
      );
      final generatedServer = Developer(
        id: 'candidate_server',
        name: '정민재',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.server},
        codePerSecond: 7,
        salary: 140,
        stress: 3,
        hireCost: 280,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDevelopers: {
            generatedWeb.id: generatedWeb,
            generatedServer.id: generatedServer,
          },
        ),
      );

      final result = await context.startProject.execute('todo_saas');

      expect(result.status, StartProjectStatus.started);
      expect(context.session.currentState.activeProjectId, 'todo_saas');

      context.dispose();
    });

    test('프로젝트를 변경해도 기존 진행도를 보존한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 40},
        ),
      );

      await context.startProject.execute('admin_page');
      await context.startProject.execute('landing_page');

      expect(context.session.currentState.activeProjectId, 'landing_page');
      expect(context.session.currentState.progressFor('landing_page'), 40);

      context.dispose();
    });
  });

  group('WriteCodeUseCase', () {
    test('코드를 현재 프로젝트 진행도에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(activeProjectId: 'landing_page'),
      );

      final result = await context.writeCode.execute(amount: 7);

      expect(result.status, WriteCodeStatus.applied);
      expect(result.appliedCode, 7);
      expect(context.session.currentState.progressFor('landing_page'), 7);

      context.dispose();
    });

    test('프로젝트 조회 중 바뀐 최신 세션을 보존하며 진행도를 저장한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 10},
        ),
        onGetProjectById: (session, _) {
          session.save(session.currentState.copyWith(money: 250));
        },
      );

      final result = await context.writeCode.execute(amount: 5);
      final state = context.session.currentState;

      expect(result.status, WriteCodeStatus.applied);
      expect(state.money, 250);
      expect(state.progressFor('landing_page'), 15);

      context.dispose();
    });

    test('외주 완료 시 보상을 지급하고 활성 프로젝트를 해제한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 99},
        ),
      );

      final result = await context.writeCode.execute();
      final state = context.session.currentState;

      expect(result.status, WriteCodeStatus.completed);
      expect(result.rewardMoney, 300);
      expect(state.money, 300);
      expect(state.activeProjectId, isNull);
      expect(state.outsourceCompletionCount('landing_page'), 1);
      expect(state.progressFor('landing_page'), 0);

      context.dispose();
    });

    test('프로젝트 완료 시 보상은 조회 중 바뀐 최신 자금에 더한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 99},
        ),
        onGetProjectById: (session, _) {
          session.save(session.currentState.copyWith(money: 250));
        },
      );

      final result = await context.writeCode.execute();
      final state = context.session.currentState;

      expect(result.status, WriteCodeStatus.completed);
      expect(state.money, 550);
      expect(state.outsourceCompletionCount('landing_page'), 1);

      context.dispose();
    });

    test('필요 코드보다 많은 입력은 남은 코드만 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 98},
        ),
      );

      final result = await context.writeCode.execute(amount: 10);

      expect(result.appliedCode, 2);
      expect(context.session.currentState.progressFor('landing_page'), 0);
      expect(context.session.currentState.money, 300);

      context.dispose();
    });

    test('개발 프로젝트 완료 시 운영 프로젝트로 이동한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'todo_saas',
          projectProgress: const {'todo_saas': 1499},
        ),
      );

      final result = await context.writeCode.execute();

      expect(result.status, WriteCodeStatus.completed);
      expect(context.session.currentState.runningProductCount('todo_saas'), 1);
      expect(
        context.session.currentState.productCompletionCount('todo_saas'),
        1,
      );
      expect(context.session.currentState.money, 0);

      context.dispose();
    });

    test('같은 외주를 반복 완료하면 완료 횟수와 보상이 누적된다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 99},
          outsourceCompletionCounts: const {'landing_page': 1},
          money: 300,
        ),
      );

      await context.writeCode.execute();

      expect(
        context.session.currentState.outsourceCompletionCount('landing_page'),
        2,
      );
      expect(context.session.currentState.money, 600);

      final restart = await context.startProject.execute('landing_page');
      expect(restart.status, StartProjectStatus.started);
      expect(context.session.currentState.progressFor('landing_page'), 0);

      context.dispose();
    });

    test('같은 개발 프로젝트를 완료하면 완료 이력과 운영 개수가 누적된다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'todo_saas',
          projectProgress: const {'todo_saas': 1499},
          productCompletionCounts: const {'todo_saas': 1},
          runningProductCounts: const {'todo_saas': 1},
        ),
      );

      await context.writeCode.execute();

      expect(context.session.currentState.runningProductCount('todo_saas'), 2);
      expect(
        context.session.currentState.productCompletionCount('todo_saas'),
        2,
      );

      context.dispose();
    });
  });

  group('TerminateOperatingProjectUseCase', () {
    test('운영 중인 개발 프로젝트를 1개 종료한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          productCompletionCounts: const {'todo_saas': 2},
          runningProductCounts: const {'todo_saas': 2},
        ),
      );

      final result = await context.terminateOperatingProject.execute(
        'todo_saas',
      );

      expect(result.status, TerminateOperatingProjectStatus.terminated);
      expect(context.session.currentState.runningProductCount('todo_saas'), 1);
      expect(
        context.session.currentState.productCompletionCount('todo_saas'),
        2,
      );

      context.dispose();
    });

    test('마지막 운영 프로젝트를 종료해도 완료 이력은 유지한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          productCompletionCounts: const {'todo_saas': 1},
          runningProductCounts: const {'todo_saas': 1},
        ),
      );

      await context.terminateOperatingProject.execute('todo_saas');

      expect(context.session.currentState.runningProductCounts, isEmpty);
      expect(
        context.session.currentState.productCompletionCount('todo_saas'),
        1,
      );

      context.dispose();
    });

    test('외주 프로젝트와 운영 중이 아닌 개발 프로젝트는 종료하지 않는다', () async {
      final context = _TestContext();

      final outsource = await context.terminateOperatingProject.execute(
        'landing_page',
      );
      final notOperating = await context.terminateOperatingProject.execute(
        'todo_saas',
      );

      expect(
        outsource.status,
        TerminateOperatingProjectStatus.notProductProject,
      );
      expect(notOperating.status, TerminateOperatingProjectStatus.notOperating);
      expect(context.session.currentState.runningProductCounts, isEmpty);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    GameSessionState? initialState,
    _ProjectLookupHook? onGetProjectById,
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    projectRepository = _FakeProjectRepository(
      _projects,
      onGetProjectById: onGetProjectById == null
          ? null
          : (projectId) => onGetProjectById(session, projectId),
    );
    developerRepository = _FakeDeveloperRepository(_developers);
    startProject = StartProjectUseCase(
      projectRepository,
      developerRepository,
      session,
    );
    writeCode = WriteCodeUseCase(projectRepository, session);
    terminateOperatingProject = TerminateOperatingProjectUseCase(
      projectRepository,
      session,
    );
  }

  late final ProjectRepository projectRepository;
  late final DeveloperRepository developerRepository;
  late final InMemoryGameSessionRepository session;
  late final StartProjectUseCase startProject;
  late final WriteCodeUseCase writeCode;
  late final TerminateOperatingProjectUseCase terminateOperatingProject;

  void dispose() => session.dispose();
}

typedef _ProjectLookupHook =
    void Function(InMemoryGameSessionRepository session, String projectId);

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
  OutsourceProject(
    id: 'admin_page',
    name: '사내 관리자 페이지',
    description: '',
    grade: ProjectGrade.d,
    requiredCode: 250,
    difficulty: ProjectDifficulty.beginner,
    rewardMoney: 750,
  ),
  OutsourceProject(
    id: 'web_server',
    name: '웹 서버 외주',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 500,
    difficulty: ProjectDifficulty.normal,
    rewardMoney: 1500,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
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
];

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김웹',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 5,
    salary: 100,
    stress: 0,
    hireCost: 0,
  ),
  Developer(
    id: 'server_dev',
    name: '박서버',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.server},
    codePerSecond: 5,
    salary: 100,
    stress: 0,
    hireCost: 0,
  ),
];

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects, {this.onGetProjectById});

  final List<Project> projects;
  final void Function(String projectId)? onGetProjectById;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async =>
      projects;

  @override
  Future<Project?> getProjectById(String id) async {
    onGetProjectById?.call(id);
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async =>
      projects.whereType<OutsourceProject>().toList(growable: false);

  @override
  Future<List<ProductProject>> getProductProjects() async =>
      projects.whereType<ProductProject>().toList(growable: false);
}

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      developers;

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
