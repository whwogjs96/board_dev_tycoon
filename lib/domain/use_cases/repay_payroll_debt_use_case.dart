import '../models/payroll_debt_state.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../services/developer_trait_effect_calculator.dart';

enum RepayPayrollDebtStatus { paid, noDebt, notEnoughMoney }

class RepayPayrollDebtResult {
  const RepayPayrollDebtResult({
    required this.status,
    this.paidAmount = 0,
    this.remainingDebt = 0,
  });

  final RepayPayrollDebtStatus status;
  final int paidAmount;
  final int remainingDebt;

  bool get didPay => status == RepayPayrollDebtStatus.paid;
}

class RepayPayrollDebtUseCase {
  const RepayPayrollDebtUseCase(
    this._gameSessionRepository,
    this._developerRepository, {
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
  }) : _developerTraitEffectCalculator = developerTraitEffectCalculator;

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;

  Future<RepayPayrollDebtResult> execute(String developerId) =>
      _gameSessionRepository.transact((session) async {
        final state = session.currentState;
        final debt = state.payrollDebts[developerId];
        if (debt == null || debt.unpaidAmount <= 0) {
          return const RepayPayrollDebtResult(
            status: RepayPayrollDebtStatus.noDebt,
          );
        }
        if (state.money <= 0) {
          return RepayPayrollDebtResult(
            status: RepayPayrollDebtStatus.notEnoughMoney,
            remainingDebt: debt.unpaidAmount,
          );
        }

        final paidAmount = state.money < debt.unpaidAmount
            ? state.money
            : debt.unpaidAmount;
        final remainingDebt = debt.unpaidAmount - paidAmount;
        final debts = Map<String, PayrollDebtState>.of(state.payrollDebts);
        if (remainingDebt <= 0) {
          debts.remove(developerId);
        } else {
          final developer =
              state.hiredDevelopers[developerId] ??
              await _developerRepository.getDeveloperById(developerId);
          final salary = developer == null
              ? 0
              : await _developerTraitEffectCalculator.salaryFor(developer);
          final countdownSeconds =
              _isBelowResignationRisk(remainingDebt, salary)
              ? 0
              : debt.resignationCountdownSeconds;
          debts[developerId] = debt.copyWith(
            unpaidAmount: remainingDebt,
            resignationCountdownSeconds: countdownSeconds,
          );
        }

        session.save(
          state.copyWith(money: state.money - paidAmount, payrollDebts: debts),
        );
        return RepayPayrollDebtResult(
          status: RepayPayrollDebtStatus.paid,
          paidAmount: paidAmount,
          remainingDebt: remainingDebt,
        );
      });
}

bool _isBelowResignationRisk(int debtAmount, int salary) {
  if (debtAmount <= 0 || salary <= 0) {
    return true;
  }
  return debtAmount * 100 ~/ salary < 200;
}
