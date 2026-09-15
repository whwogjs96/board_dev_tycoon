import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_priority.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PayrollExpenseService', () {
    test('고용 개발자 월급을 초당 인건비로 환산해 보유 자금에서 차감한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.totalSalary, 180);
      expect(result.expense, 3);
      expect(result.paid, 3);
      expect(result.unpaid, 0);
      expect(context.session.currentState.money, 97);

      context.dispose();
    });

    test('보유 자금이 부족하면 가능한 금액까지만 차감하고 부족분을 반환한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2,
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
        ),
      );

      final result = await context.service.tick();

      expect(result.expense, 3);
      expect(result.paid, 2);
      expect(result.unpaid, 1);
      expect(result.hasUnpaid, isTrue);
      expect(result.debtIncreases, {'web_dev': 1});
      expect(context.session.currentState.money, 0);
      expect(
        context.session.currentState.payrollDebts['web_dev']?.unpaidAmount,
        1,
      );

      context.dispose();
    });

    test('동일 우선순위의 체불은 직원별 보정 월급 비율로 배분한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1,
          hiredDeveloperIds: const {'alpha_dev', 'beta_dev', 'gamma_dev'},
        ),
        developers: _equalPriorityDevelopers,
      );

      final result = await context.service.tick();

      expect(result.expense, 6);
      expect(result.unpaid, 5);
      expect(result.debtIncreases, {
        'alpha_dev': 2,
        'beta_dev': 2,
        'gamma_dev': 1,
      });

      context.dispose();
    });

    test('동일 우선순위의 직원별 체불액은 정산 시간을 나눠도 같다', () async {
      final online = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'alpha_dev', 'beta_dev', 'gamma_dev'},
        ),
        developers: _equalPriorityDevelopers,
      );
      final offline = _TestContext(
        initialState: GameSessionState(
          money: 60,
          hiredDeveloperIds: const {'alpha_dev', 'beta_dev', 'gamma_dev'},
        ),
        developers: _equalPriorityDevelopers,
      );

      for (var second = 0; second < 60; second += 1) {
        online.session.save(
          online.session.currentState.copyWith(
            money: online.session.currentState.money + 1,
          ),
        );
        await online.service.tick();
      }
      await offline.service.settle(const Duration(seconds: 60));

      final onlineDebts = online.session.currentState.payrollDebts.map(
        (id, debt) => MapEntry(id, debt.unpaidAmount),
      );
      final offlineDebts = offline.session.currentState.payrollDebts.map(
        (id, debt) => MapEntry(id, debt.unpaidAmount),
      );
      expect(onlineDebts, {
        'alpha_dev': 100,
        'beta_dev': 100,
        'gamma_dev': 100,
      });
      expect(onlineDebts, offlineDebts);

      online.dispose();
      offline.dispose();
    });

    test('복원된 체불 배분 크레딧을 다음 정산에 이어서 사용한다', () async {
      final beforeRestart = _TestContext(
        initialState: GameSessionState(
          money: 1,
          hiredDeveloperIds: const {'alpha_dev', 'beta_dev', 'gamma_dev'},
        ),
        developers: _equalPriorityDevelopers,
      );

      await beforeRestart.service.tick();
      final restoredState = beforeRestart.session.currentState;
      expect(restoredState.payrollDebtAllocationCredits, {
        'alpha_dev': -120,
        'beta_dev': -120,
        'gamma_dev': 240,
      });
      beforeRestart.dispose();

      final afterRestart = _TestContext(
        initialState: restoredState,
        developers: _equalPriorityDevelopers,
      );
      for (var second = 0; second < 2; second += 1) {
        afterRestart.session.save(
          afterRestart.session.currentState.copyWith(
            money: afterRestart.session.currentState.money + 1,
          ),
        );
        await afterRestart.service.tick();
      }

      expect(
        afterRestart.session.currentState.payrollDebts.map(
          (id, debt) => MapEntry(id, debt.unpaidAmount),
        ),
        {'alpha_dev': 5, 'beta_dev': 5, 'gamma_dev': 5},
      );
      expect(
        afterRestart.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );

      afterRestart.dispose();
    });

    test('체불 우선순위가 먼저인 직원을 보호 직원보다 먼저 체불 처리한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2,
          hiredDeveloperIds: const {'web_dev', 'server_dev'},
          payrollPriorities: const {
            'web_dev': PayrollPriority.protected,
            'server_dev': PayrollPriority.early,
          },
        ),
      );

      final result = await context.service.tick();

      expect(result.expense, 3);
      expect(result.unpaid, 1);
      expect(result.debtIncreases, {'server_dev': 1});

      context.dispose();
    });

    test('활성 복지의 체불 속도 감소 효과를 체불 증가량에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1,
          hiredDeveloperIds: const {'alpha_dev', 'beta_dev', 'gamma_dev'},
        ),
        developers: _equalPriorityDevelopers,
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.payrollDebtSpeedPercent: 50,
        }),
      );

      final result = await context.service.tick();

      expect(result.expense, 6);
      expect(result.unpaid, 5);
      expect(result.debtIncreases, {
        'alpha_dev': 1,
        'beta_dev': 1,
        'gamma_dev': 1,
      });
      expect(context.session.currentState.payrollDebtReductionRemainders, {
        'gamma_dev': 50,
      });

      context.dispose();
    });

    test('체불 속도 감소 효과는 정산 시간을 나눠도 같은 체불액을 만든다', () async {
      const welfareEffectCalculator = _FixedWelfareEffectCalculator({
        WelfareEffectType.payrollDebtSpeedPercent: 50,
      });
      final online = _TestContext(
        initialState: GameSessionState(hiredDeveloperIds: const {'server_dev'}),
        welfareEffectCalculator: welfareEffectCalculator,
      );
      final offline = _TestContext(
        initialState: GameSessionState(hiredDeveloperIds: const {'server_dev'}),
        welfareEffectCalculator: welfareEffectCalculator,
      );

      for (var second = 0; second < 60; second += 1) {
        await online.service.tick();
      }
      await offline.service.settle(const Duration(seconds: 60));

      expect(
        online.session.currentState.payrollDebts['server_dev']?.unpaidAmount,
        30,
      );
      expect(
        offline.session.currentState.payrollDebts['server_dev']?.unpaidAmount,
        30,
      );
      expect(
        online.session.currentState.payrollDebtReductionRemainders,
        isEmpty,
      );
      expect(
        offline.session.currentState.payrollDebtReductionRemainders,
        isEmpty,
      );

      online.dispose();
      offline.dispose();
    });

    test('복원된 체불 감면 나머지를 다음 정산에 이어서 사용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'server_dev'},
          payrollDebts: const {'server_dev': PayrollDebtState(unpaidAmount: 1)},
          payrollDebtReductionRemainders: const {'server_dev': 50},
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.payrollDebtSpeedPercent: 50,
        }),
      );

      final result = await context.service.tick();

      expect(result.debtIncreases, isEmpty);
      expect(
        context.session.currentState.payrollDebts['server_dev']?.unpaidAmount,
        1,
      );
      expect(
        context.session.currentState.payrollDebtReductionRemainders,
        isEmpty,
      );

      context.dispose();
    });

    test('생성형 고용 개발자 스냅샷의 월급도 반영한다', () async {
      final generatedDeveloper = Developer(
        id: 'candidate_web',
        name: '한서연',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 9,
        salary: 120,
        stress: 0,
        hireCost: 300,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDevelopers: {generatedDeveloper.id: generatedDeveloper},
        ),
      );

      final result = await context.service.tick();

      expect(result.expense, 2);
      expect(context.session.currentState.money, 18);

      context.dispose();
    });

    test('개발자 특성의 월급 보정을 인건비에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          hiredDeveloperIds: const {'web_dev'},
        ),
        developerTraitEffectCalculator: const _FixedDeveloperTraitCalculator(
          salaryPercent: -50,
        ),
      );

      final result = await context.service.tick();

      expect(result.totalSalary, 60);
      expect(result.expense, 1);
      expect(context.session.currentState.money, 99);

      context.dispose();
    });

    test('나누어 떨어지지 않는 월급도 1초 틱 60회 동안 전액 차감한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );

      var totalExpense = 0;
      for (var second = 0; second < 60; second += 1) {
        totalExpense += (await context.service.tick()).expense;
      }

      expect(totalExpense, 100);
      expect(context.session.currentState.money, 900);
      expect(context.session.currentState.payrollAccrualRemainders, isEmpty);

      context.dispose();
    });

    test('1초 틱 60회와 60초 일괄 정산의 인건비가 같다', () async {
      final online = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );
      final offline = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );

      var onlineExpense = 0;
      for (var second = 0; second < 60; second += 1) {
        onlineExpense += (await online.service.tick()).expense;
      }
      final offlineResult = await offline.service.settle(
        const Duration(seconds: 60),
      );

      expect(onlineExpense, offlineResult.expense);
      expect(online.session.currentState.money, 900);
      expect(offline.session.currentState.money, 900);

      online.dispose();
      offline.dispose();
    });

    test('정산 시간을 나누어도 급여 누적 결과가 같다', () async {
      final split = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );
      final once = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );

      var splitExpense = 0;
      for (final seconds in [10, 20, 30]) {
        splitExpense += (await split.service.settle(
          Duration(seconds: seconds),
        )).expense;
      }
      final onceExpense = (await once.service.settle(
        const Duration(seconds: 60),
      )).expense;

      expect(splitExpense, onceExpense);
      expect(split.session.currentState.payrollAccrualRemainders, isEmpty);
      expect(once.session.currentState.payrollAccrualRemainders, isEmpty);

      split.dispose();
      once.dispose();
    });

    test('복원된 급여 누적 나머지를 다음 정산에 이어서 사용한다', () async {
      final beforeRestart = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
      );

      final firstExpense = (await beforeRestart.service.tick()).expense;
      final restoredState = beforeRestart.session.currentState;
      expect(restoredState.payrollAccrualRemainders, {'fractional_dev': 40});
      beforeRestart.dispose();

      final afterRestart = _TestContext(
        initialState: restoredState,
        developers: [_fractionalPayrollDeveloper],
      );
      final remainingExpense = (await afterRestart.service.settle(
        const Duration(seconds: 59),
      )).expense;

      expect(firstExpense + remainingExpense, 100);
      expect(afterRestart.session.currentState.money, 900);
      expect(
        afterRestart.session.currentState.payrollAccrualRemainders,
        isEmpty,
      );

      afterRestart.dispose();
    });

    test('특성 보정 월급의 소수 잔여분도 다음 틱으로 이월한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          hiredDeveloperIds: const {'fractional_dev'},
        ),
        developers: [_fractionalPayrollDeveloper],
        developerTraitEffectCalculator: const _FixedDeveloperTraitCalculator(
          salaryPercent: -15,
        ),
      );

      var totalExpense = 0;
      for (var second = 0; second < 60; second += 1) {
        totalExpense += (await context.service.tick()).expense;
      }

      expect(totalExpense, 85);
      expect(context.session.currentState.money, 915);
      expect(context.session.currentState.payrollAccrualRemainders, isEmpty);

      context.dispose();
    });

    test('체불률이 200% 이상이면 퇴사 카운트다운을 시작한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {'web_dev': PayrollDebtState(unpaidAmount: 240)},
        ),
      );

      final result = await context.service.tick();

      expect(result.resignedDeveloperIds, isEmpty);
      expect(
        context
            .session
            .currentState
            .payrollDebts['web_dev']
            ?.resignationCountdownSeconds,
        60,
      );

      context.dispose();
    });

    test('활성 복지의 퇴사 카운트다운 보너스를 시작 시간에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {'web_dev': PayrollDebtState(unpaidAmount: 240)},
        ),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.resignationCountdownPercent: 50,
        }),
      );

      await context.service.tick();

      expect(
        context
            .session
            .currentState
            .payrollDebts['web_dev']
            ?.resignationCountdownSeconds,
        90,
      );

      context.dispose();
    });

    test('체불률 200% 이상 상태가 유지되면 퇴사 카운트다운을 감소시킨다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {
            'web_dev': PayrollDebtState(
              unpaidAmount: 240,
              resignationCountdownSeconds: 10,
            ),
          },
        ),
      );

      await context.service.tick();

      expect(
        context
            .session
            .currentState
            .payrollDebts['web_dev']
            ?.resignationCountdownSeconds,
        9,
      );

      context.dispose();
    });

    test('체불률이 200% 아래로 내려가면 퇴사 카운트다운을 해제한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {
            'web_dev': PayrollDebtState(
              unpaidAmount: 239,
              resignationCountdownSeconds: 10,
            ),
          },
        ),
      );

      await context.service.tick();

      expect(
        context
            .session
            .currentState
            .payrollDebts['web_dev']
            ?.resignationCountdownSeconds,
        0,
      );

      context.dispose();
    });

    test('체불률이 300% 이상이면 개발자가 즉시 퇴사한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {'web_dev': PayrollDebtState(unpaidAmount: 360)},
          payrollAccrualRemainders: const {'web_dev': 40},
          payrollDebtReductionRemainders: const {'web_dev': 50},
          payrollDebtAllocationCredits: const {'web_dev': 120},
        ),
      );

      final result = await context.service.tick();

      expect(result.resignedDeveloperIds, ['web_dev']);
      expect(context.session.currentState.isDeveloperHired('web_dev'), isFalse);
      expect(context.session.currentState.payrollDebts, isEmpty);
      expect(context.session.currentState.payrollAccrualRemainders, isEmpty);
      expect(
        context.session.currentState.payrollDebtReductionRemainders,
        isEmpty,
      );
      expect(
        context.session.currentState.payrollDebtAllocationCredits,
        isEmpty,
      );

      context.dispose();
    });

    test('퇴사 카운트다운이 0이 되면 개발자가 퇴사한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 20,
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {
            'web_dev': PayrollDebtState(
              unpaidAmount: 240,
              resignationCountdownSeconds: 1,
            ),
          },
        ),
      );

      final result = await context.service.tick();

      expect(result.resignedDeveloperIds, ['web_dev']);
      expect(context.session.currentState.isDeveloperHired('web_dev'), isFalse);
      expect(context.session.currentState.payrollDebts, isEmpty);

      context.dispose();
    });

    test('고용 개발자가 없으면 차감하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 20));

      final result = await context.service.tick();

      expect(result.didPay, isFalse);
      expect(context.session.currentState.money, 20);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    List<Developer>? developers,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    service = PayrollExpenseService(
      session,
      _FakeDeveloperRepository(developers ?? _developers),
      welfareEffectCalculator: welfareEffectCalculator,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final PayrollExpenseService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

final class _FixedDeveloperTraitCalculator
    implements DeveloperTraitEffectCalculator {
  const _FixedDeveloperTraitCalculator({this.salaryPercent = 0});

  final int salaryPercent;

  @override
  Future<int> codePerSecondFor(Developer developer) async =>
      developer.codePerSecond;

  @override
  Future<int> salaryFor(Developer developer) async {
    if (salaryPercent >= 0) {
      return developer.salary * (100 + salaryPercent) ~/ 100;
    }
    return developer.salary * (100 + salaryPercent) ~/ 100;
  }

  @override
  Future<int> stressFor(Developer developer) async => developer.stress;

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

final class _FixedWelfareEffectCalculator implements WelfareEffectCalculator {
  const _FixedWelfareEffectCalculator(this.values);

  final Map<WelfareEffectType, int> values;

  @override
  Future<int> totalPercent(WelfareEffectType type) async => values[type] ?? 0;
}

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 7,
    salary: 120,
    stress: 0,
    hireCost: 200,
  ),
  Developer(
    id: 'server_dev',
    name: '이서준',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.server},
    codePerSecond: 5,
    salary: 60,
    stress: 0,
    hireCost: 180,
  ),
];

final _equalPriorityDevelopers = <Developer>[
  Developer(
    id: 'alpha_dev',
    name: '김알파',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 4,
    salary: 120,
    stress: 0,
    hireCost: 200,
  ),
  Developer(
    id: 'beta_dev',
    name: '김베타',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.server},
    codePerSecond: 4,
    salary: 120,
    stress: 0,
    hireCost: 200,
  ),
  Developer(
    id: 'gamma_dev',
    name: '김감마',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 4,
    salary: 120,
    stress: 0,
    hireCost: 200,
  ),
];

final _fractionalPayrollDeveloper = Developer(
  id: 'fractional_dev',
  name: '최윤서',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 4,
  salary: 100,
  stress: 0,
  hireCost: 200,
);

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
