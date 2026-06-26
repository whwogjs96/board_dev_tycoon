import 'dart:async';

import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/use_cases/generate_developer_candidates_use_case.dart';
import 'package:board_dev_tycoon/ui/developers/developers_ui_state.dart';
import 'package:board_dev_tycoon/ui/developers/developers_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevelopersViewModel', () {
    test('개발자를 로딩하고 화면용 상태로 변환한다', () async {
      final completer = Completer<List<Developer>>();
      final repository = _FakeDeveloperRepository(
        onGetDevelopers: (_) => completer.future,
      );
      final context = _TestContext(developerRepository: repository);
      final viewModel = context.viewModel;

      final loading = viewModel.loadDevelopers();

      expect(viewModel.state.status, DevelopersStatus.loading);

      completer.complete(_developers);
      await loading;

      expect(viewModel.state.status, DevelopersStatus.success);
      expect(viewModel.state.candidates, hasLength(3));
      expect(viewModel.state.candidates.first.name, '김민준');
      expect(viewModel.state.candidates.first.codePerSecondLabel, '4 코드/s');
      expect(viewModel.state.candidates.last.salaryLabel, '6,800');
      expect(viewModel.state.candidates.last.parts, ['웹', '서버']);

      context.dispose();
    });

    test('등급과 파트 필터를 함께 적용한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;
      await viewModel.loadDevelopers();

      viewModel.selectGrade(DeveloperGrade.a);
      viewModel.selectPart(DeveloperPart.server);

      expect(viewModel.state.candidates, hasLength(1));
      expect(viewModel.state.candidates.single.name, '문채원');

      viewModel.selectGrade(null);

      expect(viewModel.state.candidates, hasLength(2));
      context.dispose();
    });

    test('Repository 오류를 오류 상태로 변환한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) =>
              Future.error(const FormatException('invalid')),
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();

      expect(viewModel.state.status, DevelopersStatus.error);
      expect(viewModel.state.errorMessage, isNotEmpty);
      context.dispose();
    });

    test('재시도하면 강제 새로고침을 요청한다', () async {
      bool? forceRefresh;
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (value) async {
            forceRefresh = value;
            return _developers;
          },
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.retry();

      expect(forceRefresh, isTrue);
      expect(viewModel.state.status, DevelopersStatus.success);
      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required DeveloperRepository developerRepository}) {
    session = InMemoryGameSessionRepository(
      initialState: GameSessionState(welfareScore: 60),
    );
    viewModel = DevelopersViewModel(
      GenerateDeveloperCandidatesUseCase(
        developerRepository,
        const _FakeProjectRepository([]),
        session,
        nextRandomInt: (_) => 0,
      ),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final DevelopersViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}

final _developers = <Developer>[
  Developer(
    id: 'kim_minjun',
    name: '김민준',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 4,
    salary: 100,
    stress: 0,
    hireCost: 300,
    traitIds: const ['low_salary'],
  ),
  Developer(
    id: 'lim_subin',
    name: '임수빈',
    grade: DeveloperGrade.c,
    parts: const {DeveloperPart.server},
    codePerSecond: 14,
    salary: 350,
    stress: 18,
    hireCost: 1450,
  ),
  Developer(
    id: 'moon_chaewon',
    name: '문채원',
    grade: DeveloperGrade.a,
    parts: const {DeveloperPart.web, DeveloperPart.server},
    codePerSecond: 140,
    salary: 6800,
    stress: 95,
    hireCost: 28000,
    traitIds: const ['all_project_progress'],
  ),
];

final class _FakeDeveloperRepository implements DeveloperRepository {
  _FakeDeveloperRepository({required this.onGetDevelopers});

  final Future<List<Developer>> Function(bool forceRefresh) onGetDevelopers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) {
    return onGetDevelopers(forceRefresh);
  }

  @override
  Future<Developer?> getDeveloperById(String id) => throw UnimplementedError();
}

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects);

  final List<Project> projects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async =>
      projects;

  @override
  Future<Project?> getProjectById(String id) => throw UnimplementedError();

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() =>
      throw UnimplementedError();

  @override
  Future<List<ProductProject>> getProductProjects() =>
      throw UnimplementedError();
}
