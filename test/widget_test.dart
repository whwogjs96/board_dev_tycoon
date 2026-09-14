import 'package:board_dev_tycoon/main.dart';
import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('메인 화면에서 프로젝트와 개발자 탭을 사용할 수 있다', (tester) async {
    final dependencies = await _pumpApp(tester);

    expect(find.text('오늘도 코드를 밀어 넣어볼까요?'), findsOneWidget);
    expect(find.text('작업실'), findsOneWidget);
    expect(find.text('프로젝트'), findsWidgets);
    expect(find.text('개발자'), findsWidgets);
    expect(find.text('회사'), findsOneWidget);
    expect(find.text('설정'), findsOneWidget);

    await tester.tap(_navigationLabel('프로젝트'));
    await _pumpUntilFound(tester, find.text('랜딩 페이지 제작'));

    expect(find.text('외주로 자금을 모으고 자체 서비스를 운영하세요.'), findsOneWidget);
    expect(find.text('랜딩 페이지 제작'), findsOneWidget);

    final startButton = find.byKey(const Key('start-project-landing_page'));
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await _pumpFrames(tester);

    expect(find.text('0 / 100 코드'), findsOneWidget);

    dependencies.workspaceViewModel.writeCode();
    await _pumpFrames(tester);

    expect(find.text('1 / 100 코드'), findsOneWidget);

    await tester.tap(_navigationLabel('개발자'));
    await _pumpUntilFound(tester, find.text('채용 후보 5'));

    expect(find.text('채용 후보 5'), findsOneWidget);

    await tester.tap(_navigationLabel('회사'));
    await _pumpUntilFound(tester, find.text('커피 머신'));

    expect(find.text('복지 점수'), findsOneWidget);
    expect(find.text('커피 머신'), findsOneWidget);
    expect(find.text('구매'), findsWidgets);

    await tester.tap(find.widgetWithText(Tab, '장비'));
    await _pumpUntilFound(tester, find.text('개발용 PC'));

    expect(find.byKey(const Key('equipment-filter')), findsOneWidget);
    expect(find.byKey(const Key('equipment-sort')), findsOneWidget);
    expect(find.text('활성 장비'), findsOneWidget);
    expect(find.text('총 장비 레벨'), findsOneWidget);
    expect(find.text('활성 장비 효과 없음'), findsOneWidget);
    expect(find.text('개발용 PC'), findsOneWidget);

    await tester.tap(_navigationLabel('설정'));
    await _pumpUntilFound(tester, find.text('앱 알림 설정'));

    expect(find.text('앱 알림 설정'), findsOneWidget);
    expect(find.text('게임 내 알림 설정'), findsOneWidget);
    expect(find.text('복지 자동 비활성화 알림'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('위험 배너는 상세 다이얼로그를 띄우고 관련 탭으로 이동한다', (tester) async {
    final dependencies = await _pumpApp(tester);

    dependencies.gameSessionRepository.save(
      GameSessionState(
        money: 1000,
        hiredDevelopers: {_riskDeveloper.id: _riskDeveloper},
        payrollDebts: const {
          'risk_developer': PayrollDebtState(
            unpaidAmount: 500,
            resignationCountdownSeconds: 45,
          ),
        },
      ),
    );
    await _pumpUntilFound(tester, find.text('퇴사 위험 1명'));

    await tester.tap(find.text('퇴사 위험 1명'));
    await _pumpUntilFound(tester, find.text('최단 45초'));

    expect(find.textContaining('퇴사 카운트다운'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '개발자 보기'));
    await _pumpFrames(tester);
    await _pumpUntilFound(tester, find.text('재직자 1'));

    expect(find.text('재직자 1'), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('백그라운드에서는 런타임 루프를 멈추고 복귀 후 다시 시작한다', (tester) async {
    final dependencies = await _pumpApp(tester);
    dependencies.startRuntimeServices();
    expect(dependencies.gameTickService.isRunning, isTrue);
    expect(dependencies.autoCodeProductionService.isRunning, isFalse);
    expect(dependencies.economyExpenseSettlementService.isRunning, isFalse);
    expect(dependencies.activeEventSpawnService.isRunning, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _pumpFrames(tester);

    expect(dependencies.gameTickService.isRunning, isFalse);
    expect(dependencies.activeEventSpawnService.isRunning, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _pumpFrames(tester);

    expect(dependencies.gameTickService.isRunning, isTrue);
    expect(dependencies.autoCodeProductionService.isRunning, isFalse);
    expect(dependencies.economyExpenseSettlementService.isRunning, isFalse);
    expect(dependencies.activeEventSpawnService.isRunning, isTrue);

    await _disposeApp(tester);
  });
}

final _riskDeveloper = Developer(
  id: 'risk_developer',
  name: '김위험',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 5,
  salary: 600,
  stress: 0,
  hireCost: 300,
);

Future<AppDependencies> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  final dependencies = AppDependencies.inMemory();
  await tester.pumpWidget(
    BoardDevTycoonApp(key: UniqueKey(), dependencies: dependencies),
  );
  return dependencies;
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pump();
}

Finder _navigationLabel(String label) {
  return find.widgetWithText(NavigationDestination, label);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i += 1) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30; i += 1) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (tester.any(finder)) {
      return;
    }
  }
  expect(finder, findsOneWidget);
}
