import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/use_cases/incentive_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GrantIncentiveUseCase', () {
    test('인센티브 비용을 차감하고 활성 버프를 저장한다', () {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(money: 2000),
      );
      final useCase = GrantIncentiveUseCase(session);

      final result = useCase.execute('sprint_bonus');

      expect(result.status, GrantIncentiveStatus.granted);
      expect(session.currentState.money, 500);
      expect(
        session.currentState.activeIncentives['sprint_bonus']?.remainingSeconds,
        45,
      );

      session.dispose();
    });

    test('돈이 부족하면 인센티브를 적용하지 않는다', () {
      final session = InMemoryGameSessionRepository(
        initialState: GameSessionState(money: 499),
      );
      final useCase = GrantIncentiveUseCase(session);

      final result = useCase.execute('focus_time');

      expect(result.status, GrantIncentiveStatus.notEnoughMoney);
      expect(session.currentState.money, 499);
      expect(session.currentState.activeIncentives, isEmpty);

      session.dispose();
    });
  });
}
