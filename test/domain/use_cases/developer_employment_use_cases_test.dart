import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_priority.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/developer_employment_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HireDeveloperUseCase', () {
    test('조건을 만족하면 고용 비용을 차감하고 개발자를 고용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 500,
          welfareScore: 2,
          payrollDebtAllocationCredits: const {'legacy_dev': 120},
        ),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.hired);
      expect(context.session.currentState.money, 300);
      expect(context.session.currentState.isDeveloperHired('kim_minjun'), true);
      expect(
        context.session.currentState.hiredDevelopers['kim_minjun']?.name,
        '김민준',
      );
      expect(
        context.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );

      context.dispose();
    });

    test('생성형 개발자 스냅샷을 직접 고용한다', () async {
      final generatedDeveloper = Developer(
        id: 'candidate_0_0_d_web',
        name: '최유진',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 7,
        salary: 150,
        stress: 4,
        hireCost: 300,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 10,
          developerCandidates: [generatedDeveloper],
        ),
      );

      final result = await context.hireDeveloper.executeDeveloper(
        generatedDeveloper,
      );

      expect(result.status, HireDeveloperStatus.hired);
      expect(context.session.currentState.money, 700);
      expect(context.session.currentState.hiredDeveloperIds, {
        'candidate_0_0_d_web',
      });
      expect(
        context.session.currentState.hiredDevelopers['candidate_0_0_d_web'],
        same(generatedDeveloper),
      );
      expect(context.session.currentState.developerCandidates, isEmpty);

      context.dispose();
    });

    test('존재하지 않는 개발자는 고용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 1000, welfareScore: 10),
      );

      final result = await context.hireDeveloper.execute('unknown');

      expect(result.status, HireDeveloperStatus.notFound);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('이미 고용한 개발자는 중복 고용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 500,
          welfareScore: 2,
          hiredDeveloperIds: const {'kim_minjun'},
        ),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.alreadyHired);
      expect(context.session.currentState.money, 500);
      expect(context.session.currentState.hiredDeveloperIds, {'kim_minjun'});

      context.dispose();
    });

    test('고용 비용이 부족하면 고용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 199, welfareScore: 2),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.notEnoughMoney);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('복지 점수가 스트레스보다 낮으면 고용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 500, welfareScore: 1),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.insufficientWelfare);
      expect(context.session.currentState.money, 500);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('개발자 특성의 스트레스 보정을 고용 조건에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 500, welfareScore: 4),
        developerTraitEffectCalculator: const _FixedDeveloperTraitCalculator(
          stressBonus: 3,
        ),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.insufficientWelfare);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('사무실 수용 인원이 가득 차면 고용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 10,
          hiredDeveloperIds: const {'park_jihoon', 'choi_yuna'},
        ),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.officeFull);
      expect(context.session.currentState.hiredDeveloperIds, {
        'park_jihoon',
        'choi_yuna',
      });

      context.dispose();
    });

    test('사무실 확장 효과만큼 최대 고용 인원을 늘린다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 10,
          hiredDeveloperIds: const {'park_jihoon', 'choi_yuna'},
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.hireCapacity: 1,
        }),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.hired);
      expect(context.session.currentState.hiredDeveloperIds, {
        'park_jihoon',
        'choi_yuna',
        'kim_minjun',
      });

      context.dispose();
    });
  });

  group('FireDeveloperUseCase', () {
    test('고용된 개발자를 해고하고 월급 1회분을 퇴직금으로 차감한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 500,
          hiredDeveloperIds: const {'kim_minjun', 'park_jihoon'},
          payrollPriorities: const {
            'kim_minjun': PayrollPriority.protected,
            'park_jihoon': PayrollPriority.early,
          },
          payrollDebts: const {
            'kim_minjun': PayrollDebtState(unpaidAmount: 40),
            'park_jihoon': PayrollDebtState(unpaidAmount: 20),
          },
          payrollAccrualRemainders: const {'kim_minjun': 40, 'park_jihoon': 20},
          payrollDebtReductionRemainders: const {
            'kim_minjun': 75,
            'park_jihoon': 25,
          },
          payrollDebtAllocationCredits: const {
            'kim_minjun': -120,
            'park_jihoon': 120,
          },
        ),
      );

      final result = await context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.fired);
      expect(result.severance, 120);
      expect(context.session.currentState.money, 380);
      expect(context.session.currentState.hiredDeveloperIds, {'park_jihoon'});
      expect(context.session.currentState.payrollPriorities, {
        'park_jihoon': PayrollPriority.early,
      });
      expect(context.session.currentState.payrollDebts, {
        'park_jihoon': const PayrollDebtState(unpaidAmount: 20),
      });
      expect(context.session.currentState.payrollAccrualRemainders, {
        'park_jihoon': 20,
      });
      expect(context.session.currentState.payrollDebtReductionRemainders, {
        'park_jihoon': 25,
      });
      expect(
        context.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );

      context.dispose();
    });

    test('퇴직금이 부족하면 해고하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 119,
          hiredDeveloperIds: const {'kim_minjun'},
        ),
      );

      final result = await context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.notEnoughMoney);
      expect(result.severance, 120);
      expect(context.session.currentState.money, 119);
      expect(context.session.currentState.hiredDeveloperIds, {'kim_minjun'});

      context.dispose();
    });

    test('특성으로 낮아진 현재 월급을 퇴직금 기준으로 사용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 500,
          hiredDeveloperIds: const {'kim_minjun'},
        ),
        developerTraitEffectCalculator: const _FixedDeveloperTraitCalculator(
          salaryPercent: -15,
        ),
      );

      final result = await context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.fired);
      expect(result.severance, 102);
      expect(context.session.currentState.money, 398);

      context.dispose();
    });

    test('고용되지 않은 개발자는 해고하지 않는다', () async {
      final context = _TestContext();

      final result = await context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.notHired);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });
  });

  group('RefreshDeveloperCandidatesUseCase', () {
    test('비용을 지불하고 후보 새로고침을 허용한다', () {
      final context = _TestContext(initialState: GameSessionState(money: 150));
      final refresh = RefreshDeveloperCandidatesUseCase(context.session);

      final result = refresh.execute();

      expect(result.status, RefreshDeveloperCandidatesStatus.refreshed);
      expect(context.session.currentState.money, 50);

      context.dispose();
    });

    test('비용이 부족하면 후보 새로고침을 막는다', () {
      final context = _TestContext(initialState: GameSessionState(money: 99));
      final refresh = RefreshDeveloperCandidatesUseCase(context.session);

      final result = refresh.execute();

      expect(result.status, RefreshDeveloperCandidatesStatus.notEnoughMoney);
      expect(context.session.currentState.money, 99);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    GameSessionState? initialState,
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
  }) {
    developerRepository = _FakeDeveloperRepository(_developers);
    session = InMemoryGameSessionRepository(initialState: initialState);
    hireDeveloper = HireDeveloperUseCase(
      developerRepository,
      session,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
      welfareEffectCalculator: welfareEffectCalculator,
    );
    fireDeveloper = FireDeveloperUseCase(
      session,
      developerRepository,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
    );
  }

  late final DeveloperRepository developerRepository;
  late final InMemoryGameSessionRepository session;
  late final HireDeveloperUseCase hireDeveloper;
  late final FireDeveloperUseCase fireDeveloper;

  void dispose() => session.dispose();
}

final class _FixedWelfareEffectCalculator implements WelfareEffectCalculator {
  const _FixedWelfareEffectCalculator(this.values);

  final Map<WelfareEffectType, int> values;

  @override
  Future<int> totalPercent(WelfareEffectType type) async => values[type] ?? 0;
}

final class _FixedDeveloperTraitCalculator
    implements DeveloperTraitEffectCalculator {
  const _FixedDeveloperTraitCalculator({
    this.stressBonus = 0,
    this.salaryPercent = 0,
  });

  final int stressBonus;
  final int salaryPercent;

  @override
  Future<int> codePerSecondFor(Developer developer) async =>
      developer.codePerSecond;

  @override
  Future<int> salaryFor(Developer developer) async =>
      developer.salary * (100 + salaryPercent) ~/ 100;

  @override
  Future<int> stressFor(Developer developer) async {
    return developer.stress + stressBonus;
  }

  @override
  Future<int> totalClickCodePercent(Iterable<Developer> developers) async => 0;

  @override
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  ) async => 0;

  @override
  Future<int> totalOperatingIncomePercent(
    Iterable<Developer> developers,
  ) async => 0;
}

final _developers = <Developer>[
  Developer(
    id: 'kim_minjun',
    name: '김민준',
    grade: DeveloperGrade.d,
    parts: {DeveloperPart.web},
    codePerSecond: 4,
    salary: 120,
    stress: 2,
    hireCost: 200,
  ),
  Developer(
    id: 'park_jihoon',
    name: '박지훈',
    grade: DeveloperGrade.c,
    parts: {DeveloperPart.server},
    codePerSecond: 8,
    salary: 260,
    stress: 4,
    hireCost: 600,
  ),
];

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
