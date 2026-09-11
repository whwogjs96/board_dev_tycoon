import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/generate_developer_candidates_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeveloperCandidateGradeWeights', () {
    test('초기 상태는 D급만 등장한다', () {
      final weights = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(),
        _projects,
      );

      expect(_weightMap(weights), {DeveloperGrade.d: 100});
    });

    test('초급 외주 2회 완료 시 C급까지 등장한다', () {
      final weights = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(outsourceCompletionCounts: const {'landing_page': 2}),
        _projects,
      );

      expect(_weightMap(weights), {DeveloperGrade.d: 80, DeveloperGrade.c: 20});
    });

    test('C급 프로젝트 완료 또는 복지 25 이상이면 B급까지 등장한다', () {
      final completedCProject = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(productCompletionCounts: const {'todo_saas': 1}),
        _projects,
      );
      final runningWithoutCompletion = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(runningProductCounts: const {'todo_saas': 1}),
        _projects,
      );
      final welfare = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(welfareScore: 25),
        _projects,
      );

      expect(_weightMap(completedCProject), {
        DeveloperGrade.d: 55,
        DeveloperGrade.c: 35,
        DeveloperGrade.b: 10,
      });
      expect(_weightMap(welfare), _weightMap(completedCProject));
      expect(_weightMap(runningWithoutCompletion), {DeveloperGrade.d: 100});
    });

    test('B급 프로젝트 완료 또는 복지 60 이상이면 A급까지 등장한다', () {
      final completedBProject = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(outsourceCompletionCounts: const {'delivery_app': 1}),
        _projects,
      );
      final welfare = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(welfareScore: 60),
        _projects,
      );

      expect(_weightMap(completedBProject), {
        DeveloperGrade.d: 50,
        DeveloperGrade.c: 30,
        DeveloperGrade.b: 15,
        DeveloperGrade.a: 5,
      });
      expect(_weightMap(welfare), _weightMap(completedBProject));
    });

    test('A급 프로젝트 완료와 복지 100 이상을 모두 만족하면 S급까지 등장한다', () {
      final weights = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(
          welfareScore: 100,
          outsourceCompletionCounts: const {'fintech_dashboard': 1},
        ),
        _projects,
      );

      expect(_weightMap(weights), {
        DeveloperGrade.d: 40,
        DeveloperGrade.c: 30,
        DeveloperGrade.b: 18,
        DeveloperGrade.a: 10,
        DeveloperGrade.s: 2,
      });
    });

    test('고급 후보 등장 보너스는 최하위 등급 확률을 최상위 등급으로 이동한다', () {
      final cUnlocked = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(outsourceCompletionCounts: const {'landing_page': 2}),
        _projects,
        highGradeChanceBonusPercent: 5,
      );
      final bUnlocked = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(welfareScore: 25),
        _projects,
        highGradeChanceBonusPercent: 5,
      );

      expect(_weightMap(cUnlocked), {
        DeveloperGrade.d: 75,
        DeveloperGrade.c: 25,
      });
      expect(_weightMap(bUnlocked), {
        DeveloperGrade.d: 50,
        DeveloperGrade.c: 35,
        DeveloperGrade.b: 15,
      });
    });

    test('D급만 열린 상태에서는 고급 후보 등장 보너스를 적용하지 않는다', () {
      final weights = DeveloperCandidateGradeWeights.fromState(
        GameSessionState(),
        _projects,
        highGradeChanceBonusPercent: 5,
      );

      expect(_weightMap(weights), {DeveloperGrade.d: 100});
    });
  });

  group('GenerateDeveloperCandidatesUseCase', () {
    test('잠긴 등급 개발자는 후보로 뽑지 않고 생성형 후보 ID를 부여한다', () async {
      final context = _TestContext(initialState: GameSessionState());

      final candidates = await context.useCase.execute();

      expect(candidates.map((developer) => developer.grade).toSet(), {
        DeveloperGrade.d,
      });
      expect(candidates, hasLength(5));
      expect(candidates.first.id, startsWith('candidate_0_0_'));

      context.dispose();
    });

    test('같은 템플릿에서도 여러 후보를 생성할 수 있다', () async {
      final context = _TestContext(initialState: GameSessionState());

      final candidates = await context.useCase.execute();

      expect(candidates.map((developer) => developer.id).toSet(), hasLength(5));
      expect(
        candidates.map((developer) => developer.id),
        everyElement(contains('d_web')),
      );

      context.dispose();
    });

    test('D급 생성 후보의 스트레스는 0으로 고정된다', () async {
      var roll = 0;
      final context = _TestContext(
        initialState: GameSessionState(),
        nextRandomInt: (max) {
          roll += 1;
          return roll % max;
        },
      );

      final candidates = await context.useCase.execute();

      expect(
        candidates.map((developer) => developer.grade),
        everyElement(DeveloperGrade.d),
      );
      expect(candidates.map((developer) => developer.stress), everyElement(0));

      context.dispose();
    });

    test('저장된 후보가 있으면 앱 재실행 후에도 다시 생성하지 않고 그대로 반환한다', () async {
      var roll = 0;
      final cachedCandidate = Developer(
        id: 'candidate_0_0_d_web',
        name: '정하윤',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 9,
        salary: 130,
        stress: 0,
        hireCost: 320,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          developerCandidates: [cachedCandidate],
          developerCandidateGeneration: 1,
        ),
        nextRandomInt: (max) {
          roll += 1;
          return roll % max;
        },
      );

      final candidates = await context.useCase.execute();

      expect(candidates, [cachedCandidate]);
      expect(roll, 0);

      context.dispose();
    });

    test('후보를 새로 생성하면 세대값을 올리고 세션에 저장한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(developerCandidateGeneration: 3),
      );

      final candidates = await context.useCase.execute(forceRefresh: true);

      expect(candidates.first.id, startsWith('candidate_3_0_'));
      expect(context.session.currentState.developerCandidates, candidates);
      expect(context.session.currentState.developerCandidateGeneration, 4);

      context.dispose();
    });

    test('활성 복지의 고급 후보 등장 보너스를 후보 등급 추첨에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          outsourceCompletionCounts: const {'landing_page': 2},
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.candidateHighGradeChancePercent: 100,
        }),
        nextRandomInt: (max) => max == 100 ? 99 : 0,
      );

      final candidates = await context.useCase.execute(forceRefresh: true);

      expect(
        candidates.map((developer) => developer.grade),
        everyElement(DeveloperGrade.c),
      );

      context.dispose();
    });
  });
}

Map<DeveloperGrade, int> _weightMap(DeveloperCandidateGradeWeights weights) {
  return {for (final entry in weights.entries) entry.grade: entry.weight};
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    NextRandomInt? nextRandomInt,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    useCase = GenerateDeveloperCandidatesUseCase(
      _FakeDeveloperRepository(_developers),
      _FakeProjectRepository(_projects),
      session,
      welfareEffectCalculator: welfareEffectCalculator,
      nextRandomInt: nextRandomInt ?? (_) => 0,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final GenerateDeveloperCandidatesUseCase useCase;

  void dispose() => session.dispose();
}

final class _FixedWelfareEffectCalculator implements WelfareEffectCalculator {
  const _FixedWelfareEffectCalculator(this.values);

  final Map<WelfareEffectType, int> values;

  @override
  Future<int> totalPercent(WelfareEffectType type) async => values[type] ?? 0;
}

final _developers = <Developer>[
  Developer(
    id: 'd_web',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 4,
    salary: 100,
    stress: 0,
    hireCost: 200,
  ),
  Developer(
    id: 'd_server',
    name: '이서준',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.server},
    codePerSecond: 5,
    salary: 120,
    stress: 0,
    hireCost: 240,
  ),
  Developer(
    id: 'c_web',
    name: '박지민',
    grade: DeveloperGrade.c,
    parts: const {DeveloperPart.web},
    codePerSecond: 12,
    salary: 350,
    stress: 18,
    hireCost: 700,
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
  ProductProject(
    id: 'todo_saas',
    name: '할 일 관리 SaaS',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 1500,
    incomePerSecond: 25,
    maintenanceCodePerSecond: 25,
    requiredParts: {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
  OutsourceProject(
    id: 'delivery_app',
    name: '배달앱 클론',
    description: '',
    grade: ProjectGrade.b,
    requiredCode: 2500,
    difficulty: ProjectDifficulty.advanced,
    rewardMoney: 9000,
    requiredParts: {DeveloperPart.android: 1, DeveloperPart.ios: 1},
  ),
  OutsourceProject(
    id: 'fintech_dashboard',
    name: '핀테크 대시보드',
    description: '',
    grade: ProjectGrade.a,
    requiredCode: 8000,
    difficulty: ProjectDifficulty.expert,
    rewardMoney: 35000,
    requiredParts: {DeveloperPart.web: 2, DeveloperPart.server: 2},
  ),
];

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      developers;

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
