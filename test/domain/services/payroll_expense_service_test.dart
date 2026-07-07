import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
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
      expect(context.session.currentState.money, 0);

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
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    service = PayrollExpenseService(
      session,
      _FakeDeveloperRepository(_developers),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final PayrollExpenseService service;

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
