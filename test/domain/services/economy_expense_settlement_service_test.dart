import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/economy_expense_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/welfare_expense_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EconomyExpenseSettlementService', () {
    test('돈이 부족하면 급여 지급 전에 복지를 먼저 비활성화한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 3,
          welfareScore: 8,
          hiredDeveloperIds: const {'web_dev'},
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.service.settle(const Duration(seconds: 1));

      expect(result.welfareResult.disabledWelfareItemIds, {'coffee_machine'});
      expect(result.welfareResult.paid, 0);
      expect(result.payrollResult.expense, 3);
      expect(result.payrollResult.unpaid, 0);
      expect(context.session.currentState.money, 0);
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);
      expect(context.session.currentState.welfareScore, 0);
      expect(context.session.currentState.payrollDebts, isEmpty);

      context.dispose();
    });

    test('일시정지 중에는 비용을 정산하지 않고 다시 시작할 수 있다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          hiredDeveloperIds: const {'web_dev'},
        ),
      );
      context.service.start();

      await context.service.pause();
      final pausedResult = await context.service.settle(
        const Duration(seconds: 1),
      );

      expect(context.service.isRunning, isFalse);
      expect(pausedResult.payrollResult.expense, 0);
      expect(context.session.currentState.money, 100);

      context.service.start();
      expect(context.service.isRunning, isTrue);
      await context.service.pause();
      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final payrollExpenseService = PayrollExpenseService(
      session,
      _FakeDeveloperRepository(_developers),
    );
    final welfareExpenseService = WelfareExpenseService(
      session,
      _FakeWelfareRepository(_welfareItems),
    );
    service = EconomyExpenseSettlementService(
      payrollExpenseService,
      welfareExpenseService,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final EconomyExpenseSettlementService service;

  void dispose() {
    service.dispose();
    session.dispose();
  }
}

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: {DeveloperPart.web},
    codePerSecond: 5,
    salary: 180,
    stress: 0,
    hireCost: 100,
  ),
];

final _welfareItems = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '',
    purchaseCost: 500,
    welfareScore: 8,
    upkeepCostPerSecond: 3,
  ),
];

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

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
  }

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}
