import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/welfare_shutdown_priority.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameSessionState', () {
    test('개발 프로젝트의 완료 이력과 운영 개수를 별도로 저장한다', () {
      final state = GameSessionState(
        productCompletionCounts: const {'todo_saas': 3},
        runningProductCounts: const {'todo_saas': 1},
      );

      expect(state.productCompletionCount('todo_saas'), 3);
      expect(state.runningProductCount('todo_saas'), 1);
      expect(
        () => state.productCompletionCounts['todo_saas'] = 4,
        throwsUnsupportedError,
      );
    });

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

    test('구매한 복지에는 비활성화 우선순위를 저장할 수 있다', () {
      final state = GameSessionState(
        ownedWelfareItemIds: const {'coffee_machine', 'monitor_upgrade'},
        welfareShutdownPriorities: const {
          'coffee_machine': WelfareShutdownPriority.protected,
          'monitor_upgrade': WelfareShutdownPriority.early,
        },
      );

      expect(state.welfareShutdownPriorities, {
        'coffee_machine': WelfareShutdownPriority.protected,
        'monitor_upgrade': WelfareShutdownPriority.early,
      });
    });

    test('구매하지 않은 복지에는 비활성화 우선순위를 저장할 수 없다', () {
      expect(
        () => GameSessionState(
          ownedWelfareItemIds: const {'coffee_machine'},
          welfareShutdownPriorities: const {
            'monitor_upgrade': WelfareShutdownPriority.early,
          },
        ),
        throwsArgumentError,
      );
    });

    test('급여 누적 나머지는 음수일 수 없다', () {
      expect(
        () => GameSessionState(
          payrollAccrualRemainders: const {'developer_1': -1},
        ),
        throwsArgumentError,
      );
    });

    test('체불 감면 나머지는 0 이상 100 미만이어야 한다', () {
      expect(
        () => GameSessionState(
          payrollDebtReductionRemainders: const {'developer_1': -1},
        ),
        throwsArgumentError,
      );
      expect(
        () => GameSessionState(
          payrollDebtReductionRemainders: const {'developer_1': 100},
        ),
        throwsArgumentError,
      );
    });

    test('체불 배분 크레딧은 양수와 음수를 모두 보존한다', () {
      final state = GameSessionState(
        payrollDebtAllocationCredits: const {
          'developer_1': -120,
          'developer_2': 120,
        },
      );

      expect(state.payrollDebtAllocationCredits, {
        'developer_1': -120,
        'developer_2': 120,
      });
      expect(
        () => state.payrollDebtAllocationCredits['developer_1'] = 0,
        throwsUnsupportedError,
      );
    });
  });
}
