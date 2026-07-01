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
import 'package:board_dev_tycoon/domain/services/auto_code_production_service.dart';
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
          activeProjectId: 'landing_page',
          hiredDevelopers: {generatedDeveloper.id: generatedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.producedCode, 9);
      expect(context.session.currentState.progressFor('landing_page'), 9);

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
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    service = AutoCodeProductionService(
      session,
      _FakeDeveloperRepository(_developers),
      WriteCodeUseCase(_FakeProjectRepository(_projects), session),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final AutoCodeProductionService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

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
  Future<List<OutsourceProject>> getOutsourceProjects() {
    throw UnimplementedError();
  }

  @override
  Future<List<ProductProject>> getProductProjects() {
    throw UnimplementedError();
  }
}
