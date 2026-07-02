import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/services/operating_project_income_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OperatingProjectIncomeService', () {
    test('운영 중인 개발 프로젝트 수익을 돈에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          runningProductCounts: const {'todo_saas': 2, 'bug_tracker': 1},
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
        ),
      );

      final result = await context.service.tick();

      expect(result.income, 25);
      expect(context.session.currentState.money, 125);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    service = OperatingProjectIncomeService(
      session,
      _FakeProjectRepository(_projects),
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
