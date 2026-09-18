import 'dart:async';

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
import 'package:board_dev_tycoon/ui/projects/projects_ui_state.dart';
import 'package:board_dev_tycoon/ui/projects/projects_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjectsViewModel', () {
    test('프로젝트를 로딩하고 화면용 상태로 변환한다', () async {
      final completer = Completer<List<Project>>();
      final repository = _FakeProjectRepository(
        onGetProjects: (_) => completer.future,
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      final loading = viewModel.loadProjects();

      expect(viewModel.state.status, ProjectsStatus.loading);

      completer.complete(_projects);
      await loading;

      expect(viewModel.state.status, ProjectsStatus.success);
      expect(viewModel.state.outsourceProjects, hasLength(1));
      expect(viewModel.state.productProjects, hasLength(1));

      final outsource = viewModel.state.outsourceProjects.single;
      expect(outsource.name, '랜딩 페이지 제작');
      expect(outsource.badgeLabel, '초급');
      expect(outsource.primaryRewardLabel, '완료 보상 300');
      expect(outsource.requiresTeam, isFalse);

      final product = viewModel.state.productProjects.single;
      expect(product.primaryRewardLabel, '수익 +25/s');
      expect(product.secondaryRewardLabel, '유지 25 코드/s');
      expect(product.requirementsLabel, '웹 1 · 서버 1');
      expect(product.canStart, isFalse);
      expect(product.actionLabel, '팀 필요');

      context.gameSessionRepository.save(
        GameSessionState(
          outsourceCompletionCounts: const {'landing_page': 2},
          runningProductCounts: const {'todo_saas': 3},
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.state.outsourceProjects, hasLength(1));
      expect(viewModel.state.outsourceProjects.single.actionLabel, '다시 수주');
      expect(viewModel.state.outsourceProjects.single.countLabel, '완료 2회');
      expect(viewModel.state.operatingProjects, hasLength(1));
      expect(viewModel.state.operatingProjects.single.badgeLabel, '3개 운영');
      expect(
        viewModel.state.operatingProjects.single.showTerminateOperation,
        isTrue,
      );
      expect(
        viewModel.state.operatingProjects.single.primaryRewardLabel,
        '총 수익 +75/s',
      );
      expect(
        viewModel.state.operatingProjects.single.efficiencyLabel,
        '수익 효율 0%',
      );
      expect(
        viewModel.state.operatingProjects.single.actualRewardLabel,
        '실제 +0/s',
      );
      expect(
        viewModel.state.operatingProjects.single.maintenanceInputLabel,
        '유지 0/75 코드/s',
      );

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('운영 종료 시 운영 개수를 줄이고 화면 상태를 갱신한다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) async => _projects,
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      context.gameSessionRepository.save(
        GameSessionState(runningProductCounts: const {'todo_saas': 2}),
      );
      await viewModel.loadProjects();

      final terminated = await viewModel.terminateOperatingProject('todo_saas');
      await Future<void>.delayed(Duration.zero);

      expect(terminated, isTrue);
      expect(
        context.gameSessionRepository.currentState.runningProductCount(
          'todo_saas',
        ),
        1,
      );
      expect(viewModel.state.operatingProjects.single.badgeLabel, '1개 운영');

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('필요 파트를 만족하는 개발자를 고용하면 개발 프로젝트가 활성화된다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) async => _projects,
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      await viewModel.loadProjects();
      expect(viewModel.state.productProjects.single.canStart, isFalse);

      context.gameSessionRepository.save(
        GameSessionState(
          hiredDevelopers: {
            _webDeveloper.id: _webDeveloper,
            _serverDeveloper.id: _serverDeveloper,
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final product = viewModel.state.productProjects.single;
      expect(product.canStart, isTrue);
      expect(product.actionLabel, '개발 시작');

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('고용자 ID만 저장된 과거 세션도 프로젝트 조건에 반영한다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) async => _projects,
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      context.gameSessionRepository.save(
        GameSessionState(
          hiredDeveloperIds: const {'web_developer', 'server_developer'},
        ),
      );
      await viewModel.loadProjects();

      final product = viewModel.state.productProjects.single;
      expect(product.canStart, isTrue);
      expect(product.actionLabel, '개발 시작');

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('운영 프로젝트에 실제 코드 투입 기준 효율과 수익을 표시한다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) async => _projects,
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      context.gameSessionRepository.save(
        GameSessionState(
          runningProductCounts: const {'todo_saas': 3},
          hiredDevelopers: {_efficientDeveloper.id: _efficientDeveloper},
        ),
      );
      await viewModel.loadProjects();

      final operatingProject = viewModel.state.operatingProjects.single;
      expect(operatingProject.efficiencyLabel, '수익 효율 66%');
      expect(operatingProject.actualRewardLabel, '실제 +50/s');
      expect(operatingProject.maintenanceInputLabel, '유지 50/75 코드/s');

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('Repository 오류를 오류 상태로 변환한다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) => Future.error(const FormatException('invalid')),
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      await viewModel.loadProjects();

      expect(viewModel.state.status, ProjectsStatus.error);
      expect(viewModel.state.errorMessage, isNotEmpty);

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('재시도하면 강제 새로고침을 요청한다', () async {
      bool? forceRefresh;
      final repository = _FakeProjectRepository(
        onGetProjects: (value) async {
          forceRefresh = value;
          return _projects;
        },
      );
      final context = _TestContext(repository);
      final viewModel = context.viewModel;

      await viewModel.retry();

      expect(forceRefresh, isTrue);
      expect(viewModel.state.status, ProjectsStatus.success);

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });

    test('느리게 완료된 이전 세션 갱신이 최신 화면을 덮어쓰지 않는다', () async {
      final projectRepository = _FakeProjectRepository(
        onGetProjects: (_) async => _projects,
      );
      final developerRepository = _ControlledDeveloperRepository();
      final context = _TestContext(
        projectRepository,
        developerRepository: developerRepository,
      );
      final viewModel = context.viewModel;

      await viewModel.loadProjects();

      context.gameSessionRepository.save(
        GameSessionState(
          hiredDeveloperIds: const {'web_developer', 'server_developer'},
        ),
      );
      await _waitUntil(() => developerRepository.requestCount == 1);

      context.gameSessionRepository.save(GameSessionState());
      await _settleAsync();
      expect(viewModel.state.productProjects.single.canStart, isFalse);

      developerRepository.completeRequest(0, _webDeveloper);
      await _waitUntil(() => developerRepository.requestCount == 2);
      developerRepository.completeRequest(1, _serverDeveloper);
      await _settleAsync();

      expect(viewModel.state.productProjects.single.canStart, isFalse);

      viewModel.dispose();
      context.gameSessionRepository.dispose();
    });
  });
}

final class _TestContext {
  _TestContext(
    ProjectRepository projectRepository, {
    DeveloperRepository? developerRepository,
  }) {
    gameSessionRepository = InMemoryGameSessionRepository();
    final resolvedDeveloperRepository =
        developerRepository ??
        _FakeDeveloperRepository([
          _webDeveloper,
          _serverDeveloper,
          _efficientDeveloper,
        ]);
    viewModel = ProjectsViewModel(
      projectRepository,
      gameSessionRepository,
      StartProjectUseCase(
        projectRepository,
        const _FakeDeveloperRepository([]),
        gameSessionRepository,
      ),
      TerminateOperatingProjectUseCase(
        projectRepository,
        gameSessionRepository,
      ),
      developerRepository: resolvedDeveloperRepository,
    );
  }

  late final InMemoryGameSessionRepository gameSessionRepository;
  late final ProjectsViewModel viewModel;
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

final class _ControlledDeveloperRepository implements DeveloperRepository {
  final List<Completer<Developer?>> _requests = [];

  int get requestCount => _requests.length;

  void completeRequest(int index, Developer? developer) {
    _requests[index].complete(developer);
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      const [];

  @override
  Future<Developer?> getDeveloperById(String id) {
    final completer = Completer<Developer?>();
    _requests.add(completer);
    return completer.future;
  }
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100 && !condition(); attempt++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(condition(), isTrue);
}

Future<void> _settleAsync() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final _projects = <Project>[
  OutsourceProject(
    id: 'landing_page',
    name: '랜딩 페이지 제작',
    description: '첫 외주',
    grade: ProjectGrade.d,
    requiredCode: 100,
    difficulty: ProjectDifficulty.beginner,
    rewardMoney: 300,
  ),
  ProductProject(
    id: 'todo_saas',
    name: '할 일 관리 SaaS',
    description: '첫 SaaS',
    grade: ProjectGrade.c,
    requiredCode: 1500,
    incomePerSecond: 25,
    maintenanceCodePerSecond: 25,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
];

final _webDeveloper = Developer(
  id: 'web_developer',
  name: '김웹',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 4,
  salary: 100,
  stress: 0,
  hireCost: 300,
);

final _serverDeveloper = Developer(
  id: 'server_developer',
  name: '이서버',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.server},
  codePerSecond: 5,
  salary: 120,
  stress: 0,
  hireCost: 360,
);

final _efficientDeveloper = Developer(
  id: 'efficient_developer',
  name: '박효율',
  grade: DeveloperGrade.c,
  parts: const {DeveloperPart.web, DeveloperPart.server},
  codePerSecond: 50,
  salary: 600,
  stress: 10,
  hireCost: 1200,
);

final class _FakeProjectRepository implements ProjectRepository {
  _FakeProjectRepository({required this.onGetProjects});

  final Future<List<Project>> Function(bool forceRefresh) onGetProjects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) {
    return onGetProjects(forceRefresh);
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final projects = await onGetProjects(false);
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() =>
      throw UnimplementedError();

  @override
  Future<List<ProductProject>> getProductProjects() =>
      throw UnimplementedError();
}
