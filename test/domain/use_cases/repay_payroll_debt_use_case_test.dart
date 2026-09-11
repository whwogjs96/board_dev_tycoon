import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/repay_payroll_debt_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RepayPayrollDebtUseCase', () {
    test('특성 보정 월급을 기준으로 상환 후 퇴사 위험을 판정한다', () async {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          money: 10,
          hiredDevelopers: {_developer.id: _developer},
          payrollDebts: {
            _developer.id: const PayrollDebtState(
              unpaidAmount: 110,
              resignationCountdownSeconds: 30,
            ),
          },
        ),
      );
      final useCase = RepayPayrollDebtUseCase(
        session,
        _FakeDeveloperRepository([_developer]),
        developerTraitEffectCalculator: const _FixedSalaryCalculator(50),
      );

      final result = await useCase.execute(_developer.id);

      expect(result.status, RepayPayrollDebtStatus.paid);
      expect(result.remainingDebt, 100);
      expect(
        session
            .currentState
            .payrollDebts[_developer.id]
            ?.resignationCountdownSeconds,
        30,
      );
      session.dispose();
    });

    test('고용자 ID만 있는 과거 상태도 개발자를 조회해 위험을 판정한다', () async {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(
          money: 10,
          hiredDeveloperIds: {_developer.id},
          payrollDebts: {
            _developer.id: const PayrollDebtState(
              unpaidAmount: 210,
              resignationCountdownSeconds: 30,
            ),
          },
        ),
      );
      final useCase = RepayPayrollDebtUseCase(
        session,
        _FakeDeveloperRepository([_developer]),
      );

      await useCase.execute(_developer.id);

      expect(
        session
            .currentState
            .payrollDebts[_developer.id]
            ?.resignationCountdownSeconds,
        30,
      );
      session.dispose();
    });
  });
}

final _developer = Developer(
  id: 'web_dev',
  name: '김민준',
  grade: DeveloperGrade.d,
  parts: {DeveloperPart.web},
  codePerSecond: 5,
  salary: 100,
  stress: 0,
  hireCost: 300,
);

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<Developer?> getDeveloperById(String id) async =>
      developers.where((developer) => developer.id == id).firstOrNull;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      developers;
}

final class _FixedSalaryCalculator implements DeveloperTraitEffectCalculator {
  const _FixedSalaryCalculator(this.salary);

  final int salary;

  @override
  Future<int> salaryFor(Developer developer) async => salary;

  @override
  Future<int> codePerSecondFor(Developer developer) async =>
      developer.codePerSecond;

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
