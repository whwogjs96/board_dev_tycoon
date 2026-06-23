import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/game_session_state.dart';
import '../../domain/repositories/game_session_repository.dart';

class MainShellViewModel extends ChangeNotifier {
  MainShellViewModel(this._gameSessionRepository) {
    _money = _gameSessionRepository.currentState.money;
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final GameSessionRepository _gameSessionRepository;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  int _selectedIndex = 0;
  int _money = 0;

  int get selectedIndex => _selectedIndex;
  String get moneyLabel => _formatNumber(_money);

  void selectTab(int index) {
    if (_selectedIndex == index) {
      return;
    }
    _selectedIndex = index;
    notifyListeners();
  }

  void _onSessionChanged(GameSessionState session) {
    if (_money == session.money) {
      return;
    }
    _money = session.money;
    notifyListeners();
  }

  String _formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  @override
  void dispose() {
    _sessionSubscription.cancel();
    super.dispose();
  }
}
