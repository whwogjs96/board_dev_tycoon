import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/game_session_state.dart';
import '../../domain/repositories/game_session_repository.dart';
import 'settings_ui_state.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._gameSessionRepository)
    : _session = _gameSessionRepository.currentState {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
    _rebuildState();
  }

  final GameSessionRepository _gameSessionRepository;

  late GameSessionState _session;
  late final StreamSubscription<GameSessionState> _sessionSubscription;
  SettingsUiState _state = const SettingsUiState.initial();
  bool _isDisposed = false;

  SettingsUiState get state => _state;

  void setWelfareAutoDisableNotificationsEnabled(bool enabled) {
    if (_session.welfareAutoDisableNotificationsEnabled == enabled) {
      return;
    }
    _gameSessionRepository.transactSync((session) {
      session.save(
        session.currentState.copyWith(
          welfareAutoDisableNotificationsEnabled: enabled,
        ),
      );
    });
    _setNotice(enabled ? '복지 자동 비활성화 알림을 켰습니다.' : '복지 자동 비활성화 알림을 껐습니다.');
  }

  void _onSessionChanged(GameSessionState session) {
    _session = session;
    _rebuildState(noticeMessage: _state.noticeMessage);
    _notifyListeners();
  }

  void _rebuildState({String? noticeMessage}) {
    _state = SettingsUiState(
      status: SettingsStatus.success,
      welfareAutoDisableNotificationsEnabled:
          _session.welfareAutoDisableNotificationsEnabled,
      noticeMessage: noticeMessage,
    );
  }

  void _setNotice(String message) {
    _rebuildState(noticeMessage: message);
    _notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
}
