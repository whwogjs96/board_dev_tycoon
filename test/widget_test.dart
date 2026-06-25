import 'package:board_dev_tycoon/main.dart';
import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('메인 탭을 전환할 수 있다', (tester) async {
    await tester.pumpWidget(
      BoardDevTycoonApp(dependencies: AppDependencies.inMemory()),
    );

    expect(find.text('오늘도 코드를 밀어 넣어볼까요?'), findsOneWidget);
    expect(find.text('작업실'), findsOneWidget);
    expect(find.text('프로젝트'), findsWidgets);
    expect(find.text('개발자'), findsWidgets);
    expect(find.text('회사'), findsOneWidget);

    await tester.tap(_navigationLabel('프로젝트'));
    await tester.pumpAndSettle();

    expect(find.text('외주로 자금을 모으고 자체 서비스를 운영하세요.'), findsOneWidget);
    expect(find.text('랜딩 페이지 제작'), findsOneWidget);
    expect(find.text('사내 관리자 페이지'), findsOneWidget);
  });

  testWidgets('코드 작성 버튼이 프로젝트 진행도를 올린다', (tester) async {
    await tester.pumpWidget(
      BoardDevTycoonApp(dependencies: AppDependencies.inMemory()),
    );

    await tester.tap(_navigationLabel('프로젝트'));
    await tester.pumpAndSettle();
    final startButton = find.byKey(const Key('start-project-landing_page'));
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('0 / 100 코드'), findsOneWidget);

    final writeButton = find.byKey(const Key('write-code-button'));
    await tester.ensureVisible(writeButton);
    await tester.tap(writeButton);
    await tester.pump();

    expect(find.text('1 / 100 코드'), findsOneWidget);
  });

  testWidgets('개발자 탭에서 채용 후보 상세를 확인할 수 있다', (tester) async {
    await tester.pumpWidget(
      BoardDevTycoonApp(dependencies: AppDependencies.inMemory()),
    );

    await tester.tap(_navigationLabel('개발자'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('채용 후보 17'), findsOneWidget);
    expect(find.text('김민준'), findsOneWidget);

    await tester.tap(find.byKey(const Key('developer-kim_minjun')));
    await tester.pumpAndSettle();

    expect(find.text('필요 복지 점수'), findsOneWidget);
    expect(find.text('낮은 월급'), findsWidgets);
    expect(find.widgetWithText(FilledButton, '고용'), findsOneWidget);
  });
}

Finder _navigationLabel(String label) {
  return find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
}
