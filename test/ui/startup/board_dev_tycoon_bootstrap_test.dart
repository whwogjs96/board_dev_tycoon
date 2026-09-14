import 'dart:async';
import 'dart:convert';

import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:board_dev_tycoon/data/models/game_save_dto.dart';
import 'package:board_dev_tycoon/data/repositories/persistent_game_session_repository.dart';
import 'package:board_dev_tycoon/data/services/background_json_codec.dart';
import 'package:board_dev_tycoon/data/services/local_save_service.dart';
import 'package:board_dev_tycoon/data/services/string_key_value_store.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/ui/app/board_dev_tycoon_app.dart';
import 'package:board_dev_tycoon/ui/startup/board_dev_tycoon_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('복원 시간 초과 시 게임을 차단하고 새 시도로 원본을 복원한다', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);
    final store = _DelayedStore();
    store.raw = jsonEncode(
      GameSaveDto.fromDomain(
        GameSessionState(money: 750),
        savedAt: DateTime.now().toUtc(),
      ).toJson(),
    );
    final original = store.raw;
    final attempts = <AppDependencies>[];
    await tester.pumpWidget(
      BoardDevTycoonBootstrap(
        createDependencies: () {
          final repository = PersistentGameSessionRepository(
            LocalSaveService(
              store,
              jsonCodec: const BackgroundJsonCodec(useBackground: false),
            ),
            restoreTimeout: const Duration(milliseconds: 100),
          );
          final dependencies = AppDependencies.inMemory(
            sessionRepository: repository,
          );
          attempts.add(dependencies);
          return dependencies;
        },
      ),
    );
    await tester.pump();
    expect(find.byType(BoardDevTycoonApp), findsNothing);
    expect(attempts.single.gameTickService.isRunning, isFalse);
    expect(
      () => attempts.single.gameSessionRepository.save(GameSessionState()),
      throwsStateError,
    );
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(find.text('다시 시도'), findsOneWidget);
    expect(store.raw, original);
    expect(store.writes, 0);
    expect(errors, hasLength(1));
    await tester.tap(find.text('다시 시도'));
    for (var i = 0; i < 8; i++) {
      await tester.pump();
    }
    expect(find.byType(BoardDevTycoonApp), findsOneWidget);
    expect(attempts.last.gameSessionRepository.currentState.money, 750);
    expect(attempts.last.gameTickService.isRunning, isTrue);
    expect(attempts.last.autoCodeProductionService.isRunning, isFalse);
    expect(attempts.last.economyExpenseSettlementService.isRunning, isFalse);
    expect(store.writes, 1);
    await attempts.last.restoreGameSessionAndStartRuntime();
    expect(store.writes, 1);
    store.firstRead.complete(original);
    await tester.pump();
    expect(attempts.last.gameSessionRepository.currentState.money, 750);
    expect(store.writes, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
  testWidgets('첫 프레임에는 시작 화면을 보여준 뒤 앱으로 전환한다', (tester) async {
    final dependencies = AppDependencies.inMemory();

    await tester.pumpWidget(
      BoardDevTycoonBootstrap(createDependencies: () => dependencies),
    );

    expect(find.text('갈굼소프트 준비 중'), findsOneWidget);

    await tester.pump();
    await tester.pump();

    expect(find.text('오늘도 코드를 밀어 넣어볼까요?'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('의존성 생성 실패 시 시작 오류 화면을 보여준다', (tester) async {
    final reportedErrors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = reportedErrors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    await tester.pumpWidget(
      BoardDevTycoonBootstrap(
        createDependencies: () => throw StateError('startup failed'),
      ),
    );

    await tester.pump();
    await tester.pump();

    expect(find.text('앱 시작 실패'), findsOneWidget);
    expect(find.textContaining('startup failed'), findsOneWidget);
    expect(reportedErrors, hasLength(1));
  });
}

class _DelayedStore implements StringKeyValueStore {
  final firstRead = Completer<String?>();
  String? raw;
  int reads = 0;
  int writes = 0;

  @override
  Future<String?> getString(String key) async =>
      reads++ == 0 ? await firstRead.future : raw;

  @override
  Future<void> setString(String key, String value) async {
    writes++;
    raw = value;
  }

  @override
  Future<void> remove(String key) async {
    raw = null;
  }
}
