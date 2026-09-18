import 'dart:async';

import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/repositories/game_session_repository.dart';
import 'package:board_dev_tycoon/domain/services/offline_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/runtime_loop_service.dart';
import 'package:board_dev_tycoon/ui/app/game_runtime_lifecycle_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameRuntimeLifecycleController', () {
    test('백그라운드 진입 시 실행 중 루프를 기다린 뒤 한 번만 체크포인트를 저장한다', () async {
      final clock = _MutableClock(DateTime.utc(2026, 9, 9, 12));
      final repository = _RecordingGameSessionRepository();
      final pauseGate = Completer<void>();
      final runtime = _FakeRuntimeLoop(pauseGate: pauseGate);
      final controller = _createController(
        clock: clock,
        repository: repository,
        runtime: runtime,
      );
      controller.startRuntime();

      final firstEnter = controller.enterBackground();
      final duplicateEnter = controller.enterBackground();
      await Future<void>.delayed(Duration.zero);

      expect(runtime.isRunning, isFalse);
      expect(runtime.pauseCount, 1);
      expect(repository.checkpoints, isEmpty);

      pauseGate.complete();
      await Future.wait([firstEnter, duplicateEnter]);

      expect(repository.checkpoints, [clock.value]);
      controller.dispose();
      repository.dispose();
    });

    test('복귀 시 백그라운드 구간을 정산하고 저장한 뒤 런타임을 재시작한다', () async {
      final clock = _MutableClock(DateTime.utc(2026, 9, 9, 12));
      final repository = _RecordingGameSessionRepository();
      final runtime = _FakeRuntimeLoop();
      final runner = _FakeOfflineSettlementRunner();
      final settlements = <OfflineSettlementResult>[];
      final controller = GameRuntimeLifecycleController(
        gameSessionRepository: repository,
        offlineSettlementRunner: runner,
        runtimeServices: [runtime],
        onOfflineSettlement: settlements.add,
        now: clock.call,
      );
      controller.startRuntime();
      await controller.enterBackground();

      clock.value = clock.value.add(const Duration(seconds: 10));
      await controller.resume();

      expect(runner.periods, [
        (from: DateTime.utc(2026, 9, 9, 12), until: clock.value),
      ]);
      expect(repository.checkpoints, [
        DateTime.utc(2026, 9, 9, 12),
        clock.value,
      ]);
      expect(runtime.startCount, 2);
      expect(runtime.isRunning, isTrue);
      expect(settlements, [runner.result]);
      expect(controller.isResuming, isFalse);

      controller.dispose();
      repository.dispose();
    });

    test('체크포인트 저장 실패 후 복귀를 다시 요청해도 정산을 중복 실행하지 않는다', () async {
      final clock = _MutableClock(DateTime.utc(2026, 9, 9, 12));
      final repository = _RecordingGameSessionRepository();
      final runtime = _FakeRuntimeLoop();
      final runner = _FakeOfflineSettlementRunner();
      final settlements = <OfflineSettlementResult>[];
      final controller = GameRuntimeLifecycleController(
        gameSessionRepository: repository,
        offlineSettlementRunner: runner,
        runtimeServices: [runtime],
        onOfflineSettlement: settlements.add,
        now: clock.call,
      );
      controller.startRuntime();
      await controller.enterBackground();
      clock.value = clock.value.add(const Duration(seconds: 10));
      repository.failNextCheckpoint = true;

      await expectLater(controller.resume(), throwsStateError);

      expect(runner.periods, hasLength(1));
      expect(runtime.isRunning, isFalse);
      expect(settlements, isEmpty);

      await controller.resume();

      expect(runner.periods, hasLength(1));
      expect(runtime.isRunning, isTrue);
      expect(settlements, [runner.result]);

      controller.dispose();
      repository.dispose();
    });

    test('복귀 정산 중 다시 백그라운드로 가면 런타임을 시작하지 않는다', () async {
      final clock = _MutableClock(DateTime.utc(2026, 9, 9, 12));
      final repository = _RecordingGameSessionRepository();
      final runtime = _FakeRuntimeLoop();
      final settlementGate = Completer<void>();
      final runner = _FakeOfflineSettlementRunner(gate: settlementGate);
      final controller = _createController(
        clock: clock,
        repository: repository,
        runtime: runtime,
        runner: runner,
      );
      controller.startRuntime();
      await controller.enterBackground();
      clock.value = clock.value.add(const Duration(seconds: 10));

      final resume = controller.resume();
      await Future<void>.delayed(Duration.zero);
      expect(controller.isResuming, isTrue);
      final enterAgain = controller.enterBackground();
      settlementGate.complete();
      await Future.wait([resume, enterAgain]);

      expect(controller.isResuming, isFalse);
      expect(runtime.isRunning, isFalse);
      expect(runtime.startCount, 1);
      expect(repository.checkpoints.last, clock.value);

      controller.dispose();
      repository.dispose();
    });
  });
}

GameRuntimeLifecycleController _createController({
  required _MutableClock clock,
  required _RecordingGameSessionRepository repository,
  required _FakeRuntimeLoop runtime,
  _FakeOfflineSettlementRunner? runner,
}) {
  return GameRuntimeLifecycleController(
    gameSessionRepository: repository,
    offlineSettlementRunner: runner ?? _FakeOfflineSettlementRunner(),
    runtimeServices: [runtime],
    onOfflineSettlement: (_) {},
    now: clock.call,
  );
}

final class _MutableClock {
  _MutableClock(this.value);

  DateTime value;

  DateTime call() => value;
}

final class _FakeRuntimeLoop implements RuntimeLoopService {
  _FakeRuntimeLoop({this.pauseGate});

  final Completer<void>? pauseGate;
  int startCount = 0;
  int pauseCount = 0;

  @override
  bool isRunning = false;

  @override
  Future<void> pause() async {
    pauseCount += 1;
    isRunning = false;
    await pauseGate?.future;
  }

  @override
  void start() {
    startCount += 1;
    isRunning = true;
  }
}

final class _FakeOfflineSettlementRunner implements OfflineSettlementRunner {
  _FakeOfflineSettlementRunner({this.gate});

  final Completer<void>? gate;
  final List<({DateTime from, DateTime until})> periods = [];
  final OfflineSettlementResult result = const OfflineSettlementResult(
    elapsed: Duration(seconds: 10),
    appliedElapsed: Duration(seconds: 10),
    producedCode: 10,
    maintainedCode: 0,
    appliedCode: 10,
    operatingIncome: 0,
    completedProject: false,
    payrollExpense: 0,
    payrollPaid: 0,
    payrollUnpaid: 0,
    resignedDeveloperIds: [],
    welfareUpkeepCost: 0,
    welfarePaid: 0,
    disabledWelfareItemIds: {},
  );

  @override
  Future<OfflineSettlementResult> settlePeriod({
    required DateTime from,
    required DateTime until,
  }) async {
    periods.add((from: from, until: until));
    await gate?.future;
    return result;
  }
}

final class _RecordingGameSessionRepository implements GameSessionRepository {
  final List<DateTime?> checkpoints = [];
  GameSessionState _state = GameSessionState();
  int _revision = 0;
  bool _isDisposed = false;
  bool failNextCheckpoint = false;

  @override
  GameSessionState get currentState => _state;

  @override
  bool get isDisposed => _isDisposed;

  @override
  int get revision => _revision;

  @override
  Stream<GameSessionState> get stateChanges => const Stream.empty();

  @override
  Future<void> checkpoint({DateTime? savedAt}) async {
    if (failNextCheckpoint) {
      failNextCheckpoint = false;
      throw StateError('checkpoint failed');
    }
    checkpoints.add(savedAt);
  }

  @override
  void dispose() {
    _isDisposed = true;
  }

  @override
  Future<void> flush() async {}

  @override
  void save(GameSessionState state) {
    _state = state;
    _revision += 1;
  }

  @override
  bool saveIfCurrent({
    required int expectedRevision,
    required GameSessionState nextState,
  }) {
    if (_isDisposed || expectedRevision != _revision) {
      return false;
    }
    save(nextState);
    return true;
  }
}
