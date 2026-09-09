import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/repositories/game_session_repository.dart';
import '../../domain/services/offline_settlement_service.dart';
import '../../domain/services/runtime_loop_service.dart';

typedef OfflineSettlementListener =
    void Function(OfflineSettlementResult result);

final class GameRuntimeLifecycleController extends ChangeNotifier {
  GameRuntimeLifecycleController({
    required GameSessionRepository gameSessionRepository,
    required OfflineSettlementRunner offlineSettlementRunner,
    required Iterable<RuntimeLoopService> runtimeServices,
    required OfflineSettlementListener onOfflineSettlement,
    DateTime Function()? now,
  }) : _gameSessionRepository = gameSessionRepository,
       _offlineSettlementRunner = offlineSettlementRunner,
       _runtimeServices = List.unmodifiable(runtimeServices),
       _onOfflineSettlement = onOfflineSettlement,
       _now = now ?? DateTime.now;

  final GameSessionRepository _gameSessionRepository;
  final OfflineSettlementRunner _offlineSettlementRunner;
  final List<RuntimeLoopService> _runtimeServices;
  final OfflineSettlementListener _onOfflineSettlement;
  final DateTime Function() _now;

  Future<void> _operationTail = Future<void>.value();
  DateTime? _suspendedAt;
  DateTime? _settledThrough;
  OfflineSettlementResult? _pendingSettlementResult;
  bool _runtimeEnabled = false;
  bool _backgroundRequested = false;
  bool _hasBackgroundCycle = false;
  bool _resumeRequested = false;
  bool _isResuming = false;
  bool _isDisposed = false;

  bool get isResuming => _isResuming;

  void startRuntime() {
    if (_isDisposed) {
      return;
    }
    _runtimeEnabled = true;
    if (!_hasBackgroundCycle && !_backgroundRequested) {
      _startRuntimeServices();
    }
  }

  Future<void> enterBackground() {
    if (_isDisposed) {
      return Future<void>.value();
    }
    if (_backgroundRequested) {
      return _operationTail;
    }

    _backgroundRequested = true;
    _hasBackgroundCycle = true;
    final pauseFuture = Future.wait(
      _runtimeServices.map((service) => service.pause()),
    ).then<void>((_) {});
    return _enqueue(() => _finishEnteringBackground(pauseFuture));
  }

  Future<void> resume() {
    if (_isDisposed) {
      return Future<void>.value();
    }
    _backgroundRequested = false;
    if (!_hasBackgroundCycle) {
      if (_runtimeEnabled) {
        _startRuntimeServices();
      }
      return Future<void>.value();
    }
    if (_resumeRequested) {
      return _operationTail;
    }

    _resumeRequested = true;
    _setResuming(true);
    return _enqueue(() async {
      try {
        await _resumeFromBackground();
      } finally {
        _resumeRequested = false;
        _setResuming(false);
      }
    });
  }

  Future<void> _finishEnteringBackground(Future<void> pauseFuture) async {
    await pauseFuture;
    if (_isDisposed || _suspendedAt != null) {
      return;
    }

    final suspendedAt = _now().toUtc();
    _suspendedAt = suspendedAt;
    await _gameSessionRepository.checkpoint(savedAt: suspendedAt);
  }

  Future<void> _resumeFromBackground() async {
    if (_isDisposed) {
      return;
    }

    final suspendedAt = _suspendedAt;
    if (suspendedAt == null) {
      _hasBackgroundCycle = false;
      if (_runtimeEnabled && !_backgroundRequested) {
        _startRuntimeServices();
      }
      return;
    }

    final settledThrough = _settledThrough ?? _now().toUtc();
    _settledThrough = settledThrough;
    _pendingSettlementResult ??= await _offlineSettlementRunner.settlePeriod(
      from: suspendedAt,
      until: settledThrough,
    );
    if (_isDisposed) {
      return;
    }

    await _gameSessionRepository.checkpoint(savedAt: settledThrough);
    if (_isDisposed) {
      return;
    }

    final result = _pendingSettlementResult!;
    _pendingSettlementResult = null;
    _settledThrough = null;
    if (_backgroundRequested) {
      _suspendedAt = settledThrough;
    } else {
      _suspendedAt = null;
      _hasBackgroundCycle = false;
      if (_runtimeEnabled) {
        _startRuntimeServices();
      }
    }
    _onOfflineSettlement(result);
  }

  void _startRuntimeServices() {
    for (final service in _runtimeServices) {
      service.start();
    }
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    final result = _operationTail.then((_) => operation());
    _operationTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  void _setResuming(bool value) {
    if (_isDisposed || _isResuming == value) {
      return;
    }
    _isResuming = value;
    notifyListeners();
  }

  Future<void> waitForIdle() => _operationTail;

  @override
  void dispose() {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    super.dispose();
  }
}
