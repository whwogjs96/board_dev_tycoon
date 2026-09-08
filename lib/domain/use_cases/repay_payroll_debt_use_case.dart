import '../models/payroll_debt_state.dart';
import '../repositories/game_session_repository.dart';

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
  const RepayPayrollDebtUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  RepayPayrollDebtResult execute(String developerId) =>
      _gameSessionRepository.transactSync((session) {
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
          final salary = state.hiredDevelopers[developerId]?.salary ?? 0;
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
