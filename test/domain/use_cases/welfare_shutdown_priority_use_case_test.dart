import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_shutdown_priority.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_shutdown_priority_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SetWelfareShutdownPriorityUseCase', () {
    test('구매한 복지의 비활성화 우선순위를 저장한다', () {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = context.setPriority.execute(
        'coffee_machine',
        WelfareShutdownPriority.protected,
      );

      expect(result.status, SetWelfareShutdownPriorityStatus.updated);
      expect(context.session.currentState.welfareShutdownPriorities, {
        'coffee_machine': WelfareShutdownPriority.protected,
      });

      context.dispose();
    });

    test('기본 우선순위로 바꾸면 저장된 설정을 제거한다', () {
      final context = _TestContext(
        initialState: GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
          welfareShutdownPriorities: const {
            'coffee_machine': WelfareShutdownPriority.early,
          },
        ),
      );

      final result = context.setPriority.execute(
        'coffee_machine',
        WelfareShutdownPriority.normal,
      );

      expect(result.status, SetWelfareShutdownPriorityStatus.updated);
      expect(context.session.currentState.welfareShutdownPriorities, isEmpty);

      context.dispose();
    });

    test('구매하지 않은 복지에는 우선순위를 설정하지 않는다', () {
      final context = _TestContext(initialState: GameSessionState());

      final result = context.setPriority.execute(
        'coffee_machine',
        WelfareShutdownPriority.early,
      );

      expect(result.status, SetWelfareShutdownPriorityStatus.notOwned);
      expect(context.session.currentState.welfareShutdownPriorities, isEmpty);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    setPriority = SetWelfareShutdownPriorityUseCase(session);
  }

  late final InMemoryGameSessionRepository session;
  late final SetWelfareShutdownPriorityUseCase setPriority;

  void dispose() => session.dispose();
}
