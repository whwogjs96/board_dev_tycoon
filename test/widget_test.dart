import 'package:board_dev_tycoon/main.dart';
import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('메인 탭을 전환할 수 있다', (tester) async {
    await _pumpApp(tester);

    expect(find.text('오늘도 코드를 밀어 넣어볼까요?'), findsOneWidget);
    expect(find.text('작업실'), findsOneWidget);
    expect(find.text('프로젝트'), findsWidgets);
    expect(find.text('개발자'), findsWidgets);
    expect(find.text('회사'), findsOneWidget);

    await tester.tap(_navigationLabel('프로젝트'));
    await _pumpFrames(tester);

    expect(find.text('외주로 자금을 모으고 자체 서비스를 운영하세요.'), findsOneWidget);
    expect(find.text('랜딩 페이지 제작'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('코드 작성 버튼이 프로젝트 진행도를 올린다', (tester) async {
    final dependencies = await _pumpApp(tester);

    dependencies.mainShellViewModel.selectTab(1);
    await _pumpFrames(tester);
    final startButton = find.byKey(const Key('start-project-landing_page'));
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await _pumpFrames(tester);

    expect(find.text('0 / 100 코드'), findsOneWidget);

    dependencies.workspaceViewModel.writeCode();
    await _pumpFrames(tester);

    expect(find.text('1 / 100 코드'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('개발자 탭에서 채용 후보 상세를 확인할 수 있다', (tester) async {
    final dependencies = await _pumpApp(tester);

    dependencies.mainShellViewModel.selectTab(2);
    await _pumpFrames(tester);

    expect(find.text('채용 후보 4'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('developer-kim_minjun')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('김민준'), findsOneWidget);

    await _disposeApp(tester);
  });
}

Future<AppDependencies> _pumpApp(WidgetTester tester) async {
  final dependencies = AppDependencies.inMemory();
  await tester.pumpWidget(BoardDevTycoonApp(dependencies: dependencies));
  return dependencies;
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Finder _navigationLabel(String label) {
  return find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}
