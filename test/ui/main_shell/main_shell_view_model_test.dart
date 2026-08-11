import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/game_log_service.dart';
import 'package:board_dev_tycoon/domain/services/offline_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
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
      expect(settlement.moneyDeltaLabel, '+3,200');
      expect(settlement.operatingIncomeLabel, '+5,000');
      expect(settlement.payrollPaidLabel, '-1,200');
      expect(settlement.welfarePaidLabel, '-600');
      expect(settlement.producedCodeLabel, '1,200');
      expect(settlement.appliedCodeLabel, '300');
      expect(settlement.maintainedCodeLabel, '900');
      expect(settlement.payrollUnpaidLabel, '300');
      expect(settlement.disabledWelfareCountLabel, '1개');
      expect(settlement.resignedDeveloperCountLabel, '1명');
      expect(settlement.completedProject, isTrue);
      expect(settlement.hasWarning, isTrue);

      await _pumpAsync();
      expect(viewModel.logs.first.title, '오프라인 정산');

      viewModel.dismissOfflineSettlement();
      expect(viewModel.offlineSettlement, isNull);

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
  });
}

Future<void> _pumpAsync() async {
  for (var index = 0; index < 5; index += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

final class _TestContext {
  _TestContext() {
    session = InMemoryGameSessionRepository();
    viewModel = MainShellViewModel(
      session,
      const _FakeDeveloperRepository(),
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
  const _FakeDeveloperRepository();

  @override
  Future<Developer?> getDeveloperById(String id) async => null;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      const [];
}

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
