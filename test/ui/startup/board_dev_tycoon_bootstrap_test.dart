import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:board_dev_tycoon/ui/startup/board_dev_tycoon_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
