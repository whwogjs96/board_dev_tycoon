import 'dart:async';

import '../../domain/models/game_session_state.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../models/game_save_dto.dart';
import '../services/local_save_service.dart';

final class PersistentGameSessionRepository implements GameSessionRepository {
  PersistentGameSessionRepository(
    this._localSaveService, {
    DateTime Function()? now,
    this.saveDebounce = const Duration(milliseconds: 200),
  }) : _now = now ?? DateTime.now;

  final LocalSaveService _localSaveService;
  final DateTime Function() _now;
  final Duration saveDebounce;
  final StreamController<GameSessionState> _stateController =
      StreamController<GameSessionState>.broadcast(sync: true);

  GameSessionState _currentState = GameSessionState();
  Future<void> _saveQueue = Future<void>.value();
  GameSaveDto? _pendingSave;
  Timer? _saveTimer;
  Object? _lastSaveError;
  StackTrace? _lastSaveStackTrace;
  DateTime? _lastRestoredSavedAt;
  int _stateRevision = 0;
  bool _isDisposed = false;

  Future<void> initialize() async {
    _ensureNotDisposed();
    final revisionBeforeLoad = _stateRevision;
    final saveData = await _localSaveService.load();
    if (saveData != null &&
        !_isDisposed &&
        revisionBeforeLoad == _stateRevision) {
      final restoredState = saveData.toDomain();
      _currentState = restoredState;
      _lastRestoredSavedAt = saveData.lastSavedAt;
      _stateController.add(restoredState);
    }
  }

  @override
  GameSessionState get currentState => _currentState;

  @override
  Stream<GameSessionState> get stateChanges => _stateController.stream;

  DateTime? get lastRestoredSavedAt => _lastRestoredSavedAt;

  @override
  void save(GameSessionState state) {
    _ensureNotDisposed();
    _stateRevision += 1;
    _currentState = state;
    _stateController.add(state);

    _pendingSave = GameSaveDto.fromDomain(state, savedAt: _now());
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDebounce, _persistPendingSave);
  }

  void _persistPendingSave() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final saveData = _pendingSave;
    if (saveData == null) {
      return;
    }
    _pendingSave = null;

    _saveQueue = _saveQueue.then((_) async {
      try {
        await _localSaveService.save(saveData);
        _lastSaveError = null;
        _lastSaveStackTrace = null;
      } on Object catch (error, stackTrace) {
        _lastSaveError = error;
        _lastSaveStackTrace = stackTrace;
      }
    });
  }

  @override
  Future<void> flush() async {
    _persistPendingSave();
    await _saveQueue;
    final error = _lastSaveError;
    if (error != null) {
      Error.throwWithStackTrace(
        error,
        _lastSaveStackTrace ?? StackTrace.current,
      );
    }
  }

  @override
  void dispose() {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _saveTimer?.cancel();
    _stateController.close();
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError('폐기된 GameSessionRepository는 사용할 수 없습니다.');
    }
  }
}
