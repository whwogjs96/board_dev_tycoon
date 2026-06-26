import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/use_cases/developer_employment_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HireDeveloperUseCase', () {
    test('조건을 만족하면 고용 비용을 차감하고 개발자를 고용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 500, welfareScore: 2),
      );

      final result = await context.hireDeveloper.execute('kim_minjun');

      expect(result.status, HireDeveloperStatus.hired);
      expect(context.session.currentState.money, 300);
      expect(context.session.currentState.isDeveloperHired('kim_minjun'), true);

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
  });

  group('FireDeveloperUseCase', () {
    test('고용된 개발자를 해고한다', () {
      final context = _TestContext(
        initialState: GameSessionState(
          hiredDeveloperIds: const {'kim_minjun', 'park_jihoon'},
        ),
      );

      final result = context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.fired);
      expect(context.session.currentState.hiredDeveloperIds, {'park_jihoon'});

      context.dispose();
    });

    test('고용되지 않은 개발자는 해고하지 않는다', () {
      final context = _TestContext();

      final result = context.fireDeveloper.execute('kim_minjun');

      expect(result.status, FireDeveloperStatus.notHired);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({GameSessionState? initialState}) {
    developerRepository = _FakeDeveloperRepository(_developers);
    session = InMemoryGameSessionRepository(initialState: initialState);
    hireDeveloper = HireDeveloperUseCase(developerRepository, session);
    fireDeveloper = FireDeveloperUseCase(session);
  }

  late final DeveloperRepository developerRepository;
  late final InMemoryGameSessionRepository session;
  late final HireDeveloperUseCase hireDeveloper;
  late final FireDeveloperUseCase fireDeveloper;

  void dispose() => session.dispose();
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
