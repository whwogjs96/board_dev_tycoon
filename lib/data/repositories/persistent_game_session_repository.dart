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
    this.restoreTimeout = const Duration(seconds: 10),
  }) : _now = now ?? DateTime.now;

  final LocalSaveService _localSaveService;
  final DateTime Function() _now;
  final Duration saveDebounce;
  final Duration restoreTimeout;
  final StreamController<GameSessionState> _stateController =
      StreamController<GameSessionState>.broadcast(sync: true);

  GameSessionState _currentState = GameSessionState();
  Future<void> _saveQueue = Future<void>.value();
  GameSaveDto? _pendingSave;
  Timer? _saveTimer;
  Object? _lastSaveError;
  StackTrace? _lastSaveStackTrace;
  DateTime? _lastRestoredSavedAt;
  bool _initialized = false;
  bool _deferPersistence = false;
  Future<void>? _initialization;
  bool _isDisposed = false;
  int _revision = 0;

  @override
  int get revision => _revision;

  @override
  bool get isDisposed => _isDisposed;

  @override
  bool saveIfCurrent({
    required int expectedRevision,
    required GameSessionState nextState,
  }) {
    if (_isDisposed || expectedRevision != _revision) return false;
    save(nextState);
    return true;
  }

  Future<void> initialize({bool deferPersistence = false}) {
    _ensureNotDisposed();
    return _initialization ??= _restore(deferPersistence);
  }

  Future<void> _restore(bool deferPersistence) async {
    final saveData = await _localSaveService.load().timeout(restoreTimeout);
    _ensureNotDisposed();
    final restoredState = saveData?.toDomain();
    _deferPersistence = deferPersistence;
    _initialized = true;
    _revision++;
    if (restoredState != null) {
      _currentState = restoredState;
      _lastRestoredSavedAt = saveData!.lastSavedAt;
      _stateController.add(restoredState);
    }
  }

  Future<void> completeStartupRestore() async {
    _ensureNotDisposed();
    if (!_initialized) {
      throw StateError('세션 복원이 완료되지 않았습니다.');
    }
    _deferPersistence = false;
    // Commit settlement and its checkpoint together, even when nothing changed.
    await checkpoint();
  }

  @override
  GameSessionState get currentState => _currentState;

  @override
  Stream<GameSessionState> get stateChanges => _stateController.stream;

  DateTime? get lastRestoredSavedAt => _lastRestoredSavedAt;

  @override
  void save(GameSessionState state) {
    _ensureNotDisposed();
    if (!_initialized) {
      throw StateError('세션 복원 전에는 저장할 수 없습니다.');
    }
    _currentState = state;
    _revision++;

    _stageSave(state, savedAt: _now());
    _stateController.add(state);
  }

  @override
  Future<void> checkpoint({DateTime? savedAt}) async {
    _ensureNotDisposed();
    if (!_initialized) {
      throw StateError('세션 복원 전에는 체크포인트를 저장할 수 없습니다.');
    }
    _stageSave(_currentState, savedAt: savedAt ?? _now());
    await flush();
  }

  void _stageSave(GameSessionState state, {required DateTime savedAt}) {
    _pendingSave = GameSaveDto.fromDomain(state, savedAt: savedAt);
    _saveTimer?.cancel();
    if (_deferPersistence) {
      return;
    }
    _saveTimer = Timer(saveDebounce, _persistPendingSave);
  }

  void _persistPendingSave() {
    if (_deferPersistence || _isDisposed) {
      return;
    }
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
