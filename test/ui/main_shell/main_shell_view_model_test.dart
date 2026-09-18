import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_log_entry.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/game_log_service.dart';
import 'package:board_dev_tycoon/domain/services/offline_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/ui/main_shell/main_shell_ui_state.dart';
import 'package:board_dev_tycoon/ui/main_shell/main_shell_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MainShellViewModel', () {
    test('오프라인 정산 결과를 화면 요약과 최근 로그로 노출한다', () async {
      final context = _TestContext();
      final viewModel = context.viewModel;

      viewModel.showOfflineSettlement(
        const OfflineSettlementResult(
          elapsed: Duration(hours: 13),
          appliedElapsed: Duration(hours: 12),
          producedCode: 1200,
          maintainedCode: 200,
          appliedCode: 300,
          operatingIncome: 5000,
          completedProject: true,
          payrollExpense: 1500,
          payrollPaid: 1200,
          payrollUnpaid: 300,
          resignedDeveloperIds: ['dev_1'],
          welfareUpkeepCost: 700,
          welfarePaid: 600,
          disabledWelfareItemIds: {'coffee_machine'},
        ),
      );

      final settlement = viewModel.offlineSettlement!;
      expect(settlement.durationLabel, '12시간까지만 정산됨');
      expect(settlement.moneyDeltaLabel, '+3.2K');
      expect(settlement.operatingIncomeLabel, '+5K');
      expect(settlement.payrollPaidLabel, '-1.2K');
      expect(settlement.welfarePaidLabel, '-600');
      expect(settlement.producedCodeLabel, '1.2K');
      expect(settlement.appliedCodeLabel, '300');
      expect(settlement.maintainedCodeLabel, '200');
      expect(settlement.payrollUnpaidLabel, '300');
      expect(settlement.disabledWelfareCountLabel, '1개');
      expect(settlement.resignedDeveloperCountLabel, '1명');
      expect(settlement.completedProject, isTrue);
      expect(settlement.hasWarning, isTrue);

      await _pumpAsync();
      expect(viewModel.logs.first.title, '오프라인 정산');

      viewModel.dismissOfflineSettlement();
      expect(viewModel.offlineSettlement, isNull);

      viewModel.showOfflineSettlement(
        const OfflineSettlementResult(
          elapsed: Duration(hours: 13),
          appliedElapsed: Duration(hours: 12),
          producedCode: 1200,
          maintainedCode: 200,
          appliedCode: 300,
          operatingIncome: 5000,
          completedProject: true,
          payrollExpense: 1500,
          payrollPaid: 1200,
          payrollUnpaid: 300,
          resignedDeveloperIds: ['dev_1'],
          welfareUpkeepCost: 700,
          welfarePaid: 600,
          disabledWelfareItemIds: {'coffee_machine'},
        ),
      );
      expect(viewModel.offlineSettlement!.id, isNot(settlement.id));

      context.dispose();
    });

    test('변화가 없는 오프라인 정산 결과는 표시하지 않는다', () {
      final context = _TestContext();

      context.viewModel.showOfflineSettlement(
        const OfflineSettlementResult.skipped(),
      );

      expect(context.viewModel.offlineSettlement, isNull);

      context.dispose();
    });

    test('알림을 읽으면 배지를 숨기고 새 로그가 생기면 다시 표시한다', () async {
      final context = _TestContext();

      context.viewModel.addLog(
        category: GameLogCategory.system,
        title: '첫 로그',
        message: '첫 메시지',
      );
      await _pumpAsync();

      expect(context.viewModel.hasUnreadLogs, isTrue);

      context.viewModel.markLogsAsRead();
      expect(context.viewModel.hasUnreadLogs, isFalse);

      context.viewModel.addLog(
        category: GameLogCategory.project,
        title: '새 로그',
        message: '새 메시지',
      );
      await _pumpAsync();

      expect(context.viewModel.hasUnreadLogs, isTrue);

      context.dispose();
    });

    test('상단 위험 상태는 퇴사 위험을 최우선으로 표시한다', () async {
      final context = _TestContext(developers: [_developer]);

      context.session.save(
        GameSessionState(
          money: 1000,
          hiredDevelopers: {_developer.id: _developer},
          payrollDebts: const {
            'dev_1': PayrollDebtState(
              unpaidAmount: 500,
              resignationCountdownSeconds: 45,
            ),
          },
        ),
      );
      await _pumpAsync();

      expect(context.viewModel.riskLevel, HeaderRiskLevel.danger);
      expect(context.viewModel.riskType, HeaderRiskType.resignation);
      expect(context.viewModel.riskLabel, '퇴사 위험 1명');
      expect(context.viewModel.riskDetailLabel, '최단 45초');
      expect(context.viewModel.riskTargetTabIndex, 2);

      context.dispose();
    });

    test('상단 상태는 나누어 떨어지지 않는 인건비와 적자를 평균값으로 표시한다', () async {
      final fractionalDeveloper = Developer(
        id: 'fractional_dev',
        name: '최윤서',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 5,
        salary: 100,
        stress: 0,
        hireCost: 300,
      );
      final context = _TestContext(developers: [fractionalDeveloper]);

      context.session.save(
        GameSessionState(
          money: 1000,
          hiredDevelopers: {fractionalDeveloper.id: fractionalDeveloper},
        ),
      );
      await _pumpAsync();

      expect(context.viewModel.payrollExpenseLabel, '-1.7/s');
      expect(context.viewModel.netIncomeLabel, '-1.7/s');
      expect(context.viewModel.riskType, HeaderRiskType.deficit);
      expect(context.viewModel.riskLabel, '적자 1.7/s');

      context.dispose();
    });
  });
}

Future<void> _pumpAsync() async {
  for (var index = 0; index < 5; index += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

final class _TestContext {
  _TestContext({List<Developer> developers = const []}) {
    session = InMemoryGameSessionRepository();
    viewModel = MainShellViewModel(
      session,
      _FakeDeveloperRepository(developers),
      const _FakeProjectRepository(),
      const _FakeWelfareRepository(),
      const NoWelfareEffectCalculator(),
      const NoDeveloperTraitEffectCalculator(),
      GameLogService(session),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final MainShellViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<Developer?> getDeveloperById(String id) async {
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      developers;
}

final _developer = Developer(
  id: 'dev_1',
  name: '김위험',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 5,
  salary: 600,
  stress: 0,
  hireCost: 300,
);

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository();

  @override
  Future<Project?> getProjectById(String id) async => null;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async =>
      const [];

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async => const [];

  @override
  Future<List<ProductProject>> getProductProjects() async => const [];
}

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository();

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async => null;

  @override
  Future<List<WelfareItem>> getWelfareItems({
    bool forceRefresh = false,
  }) async => const [];
}
