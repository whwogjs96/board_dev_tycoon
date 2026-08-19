import 'package:board_dev_tycoon/ui/core/widgets/company_header.dart';
import 'package:board_dev_tycoon/ui/main_shell/main_shell_ui_state.dart';
import 'package:board_dev_tycoon/domain/models/game_log_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('위험 배너를 누르면 연결된 동작을 실행한다', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompanyHeader(
            moneyLabel: '1K',
            netIncomeLabel: '-10/s',
            welfareScoreLabel: '0',
            payrollExpenseLabel: '-20/s',
            riskLevel: HeaderRiskLevel.danger,
            riskLabel: '퇴사 위험 1명',
            riskDetailLabel: '최단 45초',
            onRiskPressed: () {
              tapped = true;
            },
            logs: const [],
          ),
        ),
      ),
    );

    await tester.tap(find.text('퇴사 위험 1명'));
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('알림을 열면 읽음 콜백을 실행하고 배지를 숨길 수 있다', (tester) async {
    var hasUnreadLogs = true;

    Future<void> pumpHeader() {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => CompanyHeader(
                moneyLabel: '1K',
                netIncomeLabel: '+10/s',
                welfareScoreLabel: '0',
                payrollExpenseLabel: '-0/s',
                riskLevel: HeaderRiskLevel.stable,
                riskLabel: '안정',
                riskDetailLabel: '위험 없음',
                logs: const [
                  GameLogUiModel(
                    id: 'log_1',
                    category: GameLogCategory.system,
                    title: '테스트 알림',
                    message: '테스트 메시지',
                    timeLabel: '12:00',
                  ),
                ],
                hasUnreadLogs: hasUnreadLogs,
                onNotificationsOpened: () {
                  setState(() => hasUnreadLogs = false);
                },
              ),
            ),
          ),
        ),
      );
    }

    await pumpHeader();

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);

    await tester.tap(find.byTooltip('알림'));
    await tester.pump();

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    expect(find.text('테스트 알림'), findsOneWidget);
  });
}
