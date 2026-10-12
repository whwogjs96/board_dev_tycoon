import 'dart:async';

import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_incentive.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/developer_trait.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_priority.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_trait_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/developer_employment_use_cases.dart';
import 'package:board_dev_tycoon/domain/use_cases/generate_developer_candidates_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/repay_payroll_debt_use_case.dart';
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
      expect(viewModel.state.candidates, hasLength(5));
      expect(viewModel.state.candidates.first.name, '김민준');
      expect(viewModel.state.candidates.first.codePerSecondLabel, '3 코드/s');
      expect(viewModel.state.candidates.last.salaryLabel, '90');
      expect(viewModel.state.candidates.last.parts, ['웹']);
      expect(viewModel.state.candidates.first.traits.single.name, '검소함');
      expect(viewModel.state.candidates.first.traits.single.effectLabels, [
        '월급 -15%',
      ]);
      expect(viewModel.state.canRefreshCandidates, true);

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

      viewModel.selectGrade(DeveloperGrade.d);
      viewModel.selectPart(DeveloperPart.web);

      expect(viewModel.state.candidates, hasLength(5));
      expect(viewModel.state.candidates.first.name, '김민준');

      viewModel.selectGrade(null);

      expect(viewModel.state.candidates, hasLength(5));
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

    test('생성형 후보를 고용하면 재직자 목록으로 이동하고 비용을 차감한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final candidateId = viewModel.state.candidates.first.id;
      final result = await viewModel.hireDeveloper(candidateId);

      expect(result.status, HireDeveloperStatus.hired);
      expect(context.session.currentState.money, 750);
      expect(context.session.currentState.hiredDeveloperIds, {candidateId});
      expect(viewModel.state.hiredDevelopers, hasLength(1));
      expect(
        viewModel.state.candidates.map((item) => item.id),
        isNot(contains(candidateId)),
      );

      context.dispose();
    });

    test('사무실 수용 인원이 가득 차면 후보 고용을 막는다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
        initialState: GameSessionState(
          money: 5000,
          welfareScore: 60,
          hiredDeveloperIds: const {'kim_minjun', 'lim_subin'},
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();

      expect(viewModel.state.hireCapacityLabel, '2/2');
      expect(viewModel.state.isHireCapacityFull, isTrue);
      expect(viewModel.state.candidates.first.canHire, isFalse);
      expect(
        viewModel.state.candidates.first.disabledReason,
        '사무실 수용 인원이 부족합니다.',
      );

      context.dispose();
    });

    test('사무실 확장 효과를 최대 고용 인원에 반영한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
        initialState: GameSessionState(
          money: 5000,
          welfareScore: 60,
          hiredDeveloperIds: const {'kim_minjun', 'lim_subin'},
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.hireCapacity: 2,
        }),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();

      expect(viewModel.state.hireCapacityLabel, '2/4');
      expect(viewModel.state.isHireCapacityFull, isFalse);

      context.dispose();
    });

    test('고용자 ID만 저장된 과거 세션도 재직자 목록으로 복원한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
        initialState: GameSessionState(
          money: 5000,
          welfareScore: 60,
          hiredDeveloperIds: const {'kim_minjun'},
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();

      expect(viewModel.state.hiredDevelopers, hasLength(1));
      expect(viewModel.state.hiredDevelopers.single.id, 'kim_minjun');
      expect(viewModel.state.hiredDevelopers.single.name, '김민준');

      context.dispose();
    });

    test('개발자 상세용 현재 보정 수치와 복지 부족 페널티를 계산한다', () async {
      final hiredDeveloper = _developers[2];
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
        initialState: GameSessionState(
          money: 5000,
          welfareScore: 95,
          hiredDevelopers: {hiredDeveloper.id: hiredDeveloper},
          activeIncentives: {
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 30,
            ),
          },
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.developerCodePercent: 10,
        }),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final developer = viewModel.state.hiredDevelopers.single;

      expect(developer.codePerSecondLabel, '140 코드/s');
      expect(developer.currentCodePerSecondLabel, '199 코드/s');
      expect(developer.codeAdjustmentLabels, [
        '특성 +15%',
        '복지 부족 -25%',
        '복지/장비 +10%',
        '인센티브 +50%',
      ]);
      expect(developer.currentSalaryLabel, '6.8K');
      expect(developer.currentPayrollCostPerSecondLabel, '113.3/s');
      expect(developer.currentStressLabel, '100');
      expect(developer.payrollStatusLabel, '정상 지급 중');
      expect(developer.payrollStatusDescription, '현재 밀린 월급이 없습니다.');
      expect(developer.welfareComparison.isEnough, isFalse);
      expect(developer.welfareComparison.message, '복지 5 부족');

      context.dispose();
    });

    test('고용 버튼은 특성 보정 스트레스를 기준으로 비활성화한다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => [_developers[2]],
        ),
        initialState: GameSessionState(
          money: 50000,
          welfareScore: 95,
          developerCandidates: [_developers[2]],
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final candidate = viewModel.state.candidates.single;

      expect(candidate.stressLabel, '95');
      expect(candidate.currentStressLabel, '100');
      expect(candidate.canHire, isFalse);
      expect(candidate.disabledReason, '복지 점수가 부족합니다.');

      final result = await viewModel.hireDeveloper(candidate.id);

      expect(result.status, HireDeveloperStatus.insufficientWelfare);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('이력서 새로고침은 비용을 차감하고 새 후보 세대를 만든다', () async {
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final firstCandidateId = viewModel.state.candidates.first.id;
      await viewModel.refreshCandidates();

      expect(context.session.currentState.money, 900);
      expect(viewModel.state.candidates.first.id, isNot(firstCandidateId));
      expect(viewModel.state.noticeMessage, contains('이력서'));

      context.dispose();
    });

    test('이력서 새로고침 중에는 필터와 기존 후보 상태를 유지한다', () async {
      var calls = 0;
      final refreshCompleter = Completer<List<Developer>>();
      final context = _TestContext(
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) {
            calls += 1;
            if (calls == 1) {
              return Future.value(_developers);
            }
            return refreshCompleter.future;
          },
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      viewModel.selectGrade(DeveloperGrade.d);
      viewModel.selectPart(DeveloperPart.web);
      final currentCandidateIds = viewModel.state.candidates
          .map((candidate) => candidate.id)
          .toList(growable: false);

      final refresh = viewModel.refreshCandidates();

      expect(viewModel.state.status, DevelopersStatus.success);
      expect(viewModel.state.isRefreshing, true);
      expect(viewModel.state.selectedGrade, DeveloperGrade.d);
      expect(viewModel.state.selectedPart, DeveloperPart.web);
      expect(
        viewModel.state.candidates.map((candidate) => candidate.id),
        currentCandidateIds,
      );

      refreshCompleter.complete(_developers);
      await refresh;

      expect(viewModel.state.status, DevelopersStatus.success);
      expect(viewModel.state.isRefreshing, false);

      context.dispose();
    });

    test('재직자를 해고하면 특성이 반영된 월급만큼 퇴직금을 차감하고 목록에서 제거한다', () async {
      final hiredDeveloper = _developers.first;
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 60,
          hiredDevelopers: {hiredDeveloper.id: hiredDeveloper},
          payrollDebtAllocationCredits: {hiredDeveloper.id: 120},
        ),
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final result = await viewModel.fireDeveloper(hiredDeveloper.id);

      expect(result.status, FireDeveloperStatus.fired);
      expect(result.severance, 85);
      expect(context.session.currentState.money, 915);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);
      expect(
        context.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );
      expect(viewModel.state.hiredDevelopers, isEmpty);

      context.dispose();
    });

    test('재직자의 체불 우선순위를 설정하고 기본값이면 설정을 제거한다', () async {
      final hiredDeveloper = _developers.first;
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 60,
          hiredDevelopers: {hiredDeveloper.id: hiredDeveloper},
          payrollDebtAllocationCredits: {hiredDeveloper.id: 120},
        ),
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      viewModel.setPayrollPriority(
        hiredDeveloper.id,
        PayrollPriority.protected,
      );

      expect(context.session.currentState.payrollPriorities, {
        hiredDeveloper.id: PayrollPriority.protected,
      });
      expect(
        viewModel.state.hiredDevelopers.single.payrollPriority,
        PayrollPriority.protected,
      );
      expect(viewModel.state.hiredDevelopers.single.payrollPriorityLabel, '보호');
      expect(
        context.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );

      viewModel.setPayrollPriority(hiredDeveloper.id, PayrollPriority.normal);

      expect(context.session.currentState.payrollPriorities, isEmpty);
      expect(
        viewModel.state.hiredDevelopers.single.payrollPriority,
        PayrollPriority.normal,
      );

      context.dispose();
    });

    test('재직자의 밀린 월급을 지급한다', () async {
      final hiredDeveloper = _developers.first;
      final context = _TestContext(
        initialState: GameSessionState(
          money: 40,
          welfareScore: 60,
          hiredDevelopers: {hiredDeveloper.id: hiredDeveloper},
          payrollDebts: {
            hiredDeveloper.id: const PayrollDebtState(unpaidAmount: 30),
          },
        ),
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      expect(
        viewModel.state.hiredDevelopers.single.payrollStatusLabel,
        '체불 누적 중',
      );
      expect(
        viewModel.state.hiredDevelopers.single.payrollStatusDescription,
        '밀린 월급 지급으로 체불을 줄일 수 있습니다.',
      );

      final result = await viewModel.repayPayrollDebt(hiredDeveloper.id);

      expect(result.status, RepayPayrollDebtStatus.paid);
      expect(result.paidAmount, 30);
      expect(context.session.currentState.money, 10);
      expect(context.session.currentState.payrollDebts, isEmpty);
      expect(viewModel.state.hiredDevelopers.single.payrollDebtAmount, 0);

      context.dispose();
    });

    test('밀린 월급 지급 후 체불률이 200% 아래면 퇴사 카운트다운을 해제한다', () async {
      final hiredDeveloper = _developers.first;
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          welfareScore: 60,
          hiredDevelopers: {hiredDeveloper.id: hiredDeveloper},
          payrollDebts: {
            hiredDeveloper.id: const PayrollDebtState(
              unpaidAmount: 180,
              resignationCountdownSeconds: 30,
            ),
          },
        ),
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();
      final result = await viewModel.repayPayrollDebt(hiredDeveloper.id);

      expect(result.status, RepayPayrollDebtStatus.paid);
      expect(result.paidAmount, 20);
      expect(
        context
            .session
            .currentState
            .payrollDebts[hiredDeveloper.id]
            ?.unpaidAmount,
        160,
      );
      expect(
        context
            .session
            .currentState
            .payrollDebts[hiredDeveloper.id]
            ?.resignationCountdownSeconds,
        0,
      );
      expect(
        viewModel.state.hiredDevelopers.single.payrollResignationCountdownLabel,
        isEmpty,
      );

      context.dispose();
    });

    test('위험 직원 보기 필터는 체불 또는 퇴사 위험 직원만 표시한다', () async {
      final safeDeveloper = _developers.first;
      final debtDeveloper = _developers.last;
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 60,
          hiredDevelopers: {
            safeDeveloper.id: safeDeveloper,
            debtDeveloper.id: debtDeveloper,
          },
          payrollDebts: {
            debtDeveloper.id: const PayrollDebtState(unpaidAmount: 40),
          },
        ),
        developerRepository: _FakeDeveloperRepository(
          onGetDevelopers: (_) async => _developers,
        ),
      );
      final viewModel = context.viewModel;

      await viewModel.loadDevelopers();

      expect(viewModel.state.hiredDevelopers, hasLength(2));
      expect(viewModel.state.payrollRiskDeveloperCount, 1);

      viewModel.setShowPayrollRiskOnly(true);

      expect(viewModel.state.showPayrollRiskOnly, isTrue);
      expect(viewModel.state.hiredDevelopers, hasLength(1));
      expect(viewModel.state.hiredDevelopers.single.id, debtDeveloper.id);

      viewModel.setShowPayrollRiskOnly(false);

      expect(viewModel.state.hiredDevelopers, hasLength(2));

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required DeveloperRepository developerRepository,
    GameSessionState? initialState,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
  }) {
    session = InMemoryGameSessionRepository(
      initialState:
          initialState ?? GameSessionState(money: 1000, welfareScore: 60),
    );
    viewModel = DevelopersViewModel(
      GenerateDeveloperCandidatesUseCase(
        developerRepository,
        const _FakeProjectRepository([]),
        session,
        nextRandomInt: (_) => 0,
      ),
      HireDeveloperUseCase(
        developerRepository,
        session,
        developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
          _FakeDeveloperTraitRepository(_traits),
        ),
        welfareEffectCalculator: welfareEffectCalculator,
      ),
      FireDeveloperUseCase(
        session,
        developerRepository,
        developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
          _FakeDeveloperTraitRepository(_traits),
        ),
      ),
      RefreshDeveloperCandidatesUseCase(session),
      RepayPayrollDebtUseCase(
        session,
        developerRepository,
        developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
          _FakeDeveloperTraitRepository(_traits),
        ),
      ),
      session,
      developerTraitRepository: _FakeDeveloperTraitRepository(_traits),
      developerRepository: developerRepository,
      welfareEffectCalculator: welfareEffectCalculator,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final DevelopersViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}

final class _FixedWelfareEffectCalculator implements WelfareEffectCalculator {
  const _FixedWelfareEffectCalculator(this.values);

  final Map<WelfareEffectType, int> values;

  @override
  Future<int> totalPercent(WelfareEffectType type) async => values[type] ?? 0;
}

final class _FakeDeveloperTraitRepository implements DeveloperTraitRepository {
  const _FakeDeveloperTraitRepository(this.traits);

  final List<DeveloperTrait> traits;

  @override
  Future<List<DeveloperTrait>> getTraits({bool forceRefresh = false}) async =>
      traits;

  @override
  Future<DeveloperTrait?> getTraitById(String id) async {
    for (final trait in traits) {
      if (trait.id == id) {
        return trait;
      }
    }
    return null;
  }
}

final _traits = <DeveloperTrait>[
  DeveloperTrait(
    id: 'low_salary',
    name: '검소함',
    description: '같은 등급 대비 낮은 급여를 요구합니다.',
    effects: const DeveloperTraitEffects(salaryPercent: -15),
  ),
  DeveloperTrait(
    id: 'all_project_progress',
    name: '풀스택 가속',
    description: '대부분의 작업에서 높은 생산성을 냅니다.',
    effects: const DeveloperTraitEffects(
      codeProductionPercent: 15,
      stressBonus: 5,
    ),
  ),
];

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
  Future<Developer?> getDeveloperById(String id) async {
    final developers = await onGetDevelopers(false);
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
