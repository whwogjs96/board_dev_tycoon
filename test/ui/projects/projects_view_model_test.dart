import 'dart:async';

import 'package:board_dev_tycoon/data/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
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
      final viewModel = ProjectsViewModel(repository);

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

      viewModel.dispose();
    });

    test('Repository 오류를 오류 상태로 변환한다', () async {
      final repository = _FakeProjectRepository(
        onGetProjects: (_) => Future.error(const FormatException('invalid')),
      );
      final viewModel = ProjectsViewModel(repository);

      await viewModel.loadProjects();

      expect(viewModel.state.status, ProjectsStatus.error);
      expect(viewModel.state.errorMessage, isNotEmpty);

      viewModel.dispose();
    });

    test('재시도하면 강제 새로고침을 요청한다', () async {
      bool? forceRefresh;
      final repository = _FakeProjectRepository(
        onGetProjects: (value) async {
          forceRefresh = value;
          return _projects;
        },
      );
      final viewModel = ProjectsViewModel(repository);

      await viewModel.retry();

      expect(forceRefresh, isTrue);
      expect(viewModel.state.status, ProjectsStatus.success);

      viewModel.dispose();
    });
  });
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

final class _FakeProjectRepository implements ProjectRepository {
  _FakeProjectRepository({required this.onGetProjects});

  final Future<List<Project>> Function(bool forceRefresh) onGetProjects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) {
    return onGetProjects(forceRefresh);
  }

  @override
  Future<Project?> getProjectById(String id) => throw UnimplementedError();

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() =>
      throw UnimplementedError();

  @override
  Future<List<ProductProject>> getProductProjects() =>
      throw UnimplementedError();
}
