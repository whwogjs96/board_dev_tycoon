import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameSessionState', () {
    test('구매한 복지와 활성화된 복지를 저장한다', () {
      final state = GameSessionState(
        ownedWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
        activeWelfareItemIds: const {'coffee_machine'},
      );

      expect(state.ownedWelfareItemIds, {'coffee_machine', 'monitor_upgrade'});
      expect(state.activeWelfareItemIds, {'coffee_machine'});
    });

    test('구매하지 않은 복지는 활성화할 수 없다', () {
      expect(
        () => GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'monitor_upgrade'},
        ),
        throwsArgumentError,
      );
    });
  });
}
