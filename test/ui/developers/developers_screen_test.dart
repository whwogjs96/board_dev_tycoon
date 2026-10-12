import 'package:board_dev_tycoon/config/dependencies.dart';
import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/ui/developers/developers_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('재직자 카드는 현재 값과 복지 부족 페널티를 보여주고 누르면 상세 시트를 연다', (tester) async {
    final dependencies = AppDependencies.inMemory(
      sessionRepository: InMemoryGameSessionRepository(
        initialState: GameSessionState(
          money: 1000,
          welfareScore: 22,
          hiredDevelopers: {_stressedDeveloper.id: _stressedDeveloper},
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DevelopersScreen(viewModel: dependencies.developersViewModel),
        ),
      ),
    );
    await _pumpUntilFound(tester, find.text('재직자 1'));
    await tester.tap(find.text('재직자 1'));
    await _pumpFrames(tester);
    await _pumpUntilFound(tester, find.text('최유진'));

    final card = find.byKey(const Key('developer-stressed_dev'));
    expect(
      find.descendant(of: card, matching: find.text('복지 부족 -15%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('34 코드/s')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('인건비')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('고용 비용')),
      findsNothing,
    );

    await tester.tap(card);
    await _pumpFrames(tester);
    await _pumpUntilFound(tester, find.text('기본 코드 생산량'));

    expect(find.text('복지 부족 -15%'), findsWidgets);
    expect(find.widgetWithText(FilledButton, '고용'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    dependencies.dispose();
  });
}

final _stressedDeveloper = Developer(
  id: 'stressed_dev',
  name: '최유진',
  grade: DeveloperGrade.b,
  parts: const {DeveloperPart.web},
  codePerSecond: 40,
  salary: 1000,
  stress: 25,
  hireCost: 2000,
);

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 40; attempt += 1) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('위젯을 찾지 못했습니다: $finder');
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 20; frame += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
