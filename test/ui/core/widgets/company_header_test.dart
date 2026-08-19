import 'package:board_dev_tycoon/ui/core/widgets/company_header.dart';
import 'package:board_dev_tycoon/ui/main_shell/main_shell_ui_state.dart';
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
}
