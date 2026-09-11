import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/services/unlock_condition_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UnlockConditionEvaluator', () {
    test('D등급 프로젝트 3회 완료 조건을 판정한다', () async {
      final evaluator = UnlockConditionEvaluator(
        _FakeProjectRepository(_projects),
      );

      final locked = await evaluator.evaluate(
        const ['complete_d_projects_3'],
        GameSessionState(outsourceCompletionCounts: const {'landing_page': 2}),
      );
      final unlocked = await evaluator.evaluate(
        const ['complete_d_projects_3'],
        GameSessionState(outsourceCompletionCounts: const {'landing_page': 3}),
      );

      expect(locked.isUnlocked, isFalse);
      expect(locked.unmetConditionLabels, ['D등급 프로젝트 3회 완료']);
      expect(unlocked.isUnlocked, isTrue);
    });

    test('후보 등급 해금 조건을 판정한다', () async {
      final evaluator = UnlockConditionEvaluator(
        _FakeProjectRepository(_projects),
      );

      final bGrade = await evaluator.evaluate(const [
        'unlock_b_grade',
      ], GameSessionState(productCompletionCounts: const {'todo_saas': 1}));
      final runningWithoutCompletion = await evaluator.evaluate(const [
        'unlock_b_grade',
      ], GameSessionState(runningProductCounts: const {'todo_saas': 1}));
      final aGrade = await evaluator.evaluate(const [
        'unlock_a_grade',
      ], GameSessionState(welfareScore: 60));
      final sGradeLocked = await evaluator.evaluate(const [
        'unlock_s_grade',
      ], GameSessionState(welfareScore: 100));
      final sGradeUnlocked = await evaluator.evaluate(
        const ['unlock_s_grade'],
        GameSessionState(
          welfareScore: 100,
          productCompletionCounts: const {'enterprise_tool': 1},
        ),
      );

      expect(bGrade.isUnlocked, isTrue);
      expect(runningWithoutCompletion.isUnlocked, isFalse);
      expect(aGrade.isUnlocked, isTrue);
      expect(sGradeLocked.isUnlocked, isFalse);
      expect(sGradeUnlocked.isUnlocked, isTrue);
    });
  });
}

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
    requiredParts: const {DeveloperPart.web: 1},
  ),
  ProductProject(
    id: 'enterprise_tool',
    name: '엔터프라이즈 툴',
    description: '',
    grade: ProjectGrade.a,
    requiredCode: 2000,
    incomePerSecond: 200,
    maintenanceCodePerSecond: 50,
    requiredParts: const {DeveloperPart.server: 1},
  ),
];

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
