import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/ui/settings/settings_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SettingsViewModel', () {
    test('복지 자동 비활성화 알림 설정을 화면 상태로 노출한다', () {
      final context = _TestContext(
        initialState: GameSessionState(
          welfareAutoDisableNotificationsEnabled: false,
        ),
      );

      expect(
        context.viewModel.state.welfareAutoDisableNotificationsEnabled,
        false,
      );

      context.dispose();
    });

    test('복지 자동 비활성화 알림 설정을 저장한다', () {
      final context = _TestContext(initialState: GameSessionState());

      context.viewModel.setWelfareAutoDisableNotificationsEnabled(false);

      expect(
        context.session.currentState.welfareAutoDisableNotificationsEnabled,
        false,
      );
      expect(
        context.viewModel.state.welfareAutoDisableNotificationsEnabled,
        false,
      );
      expect(context.viewModel.state.noticeMessage, '복지 자동 비활성화 알림을 껐습니다.');

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required GameSessionState initialState}) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    viewModel = SettingsViewModel(session);
  }

  late final InMemoryGameSessionRepository session;
  late final SettingsViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}
