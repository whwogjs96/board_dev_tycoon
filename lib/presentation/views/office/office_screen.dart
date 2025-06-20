import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/number_display_utils.dart';
import '../../viewmodels/office/office_viewmodel.dart';
import '../../widgets/resource_display_widget.dart';

class OfficeScreen extends StatefulWidget {
  const OfficeScreen({super.key});

  @override
  State<OfficeScreen> createState() => _OfficeScreenState();
}

class _OfficeScreenState extends State<OfficeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // initState에서 context를 안전하게 사용하기 위함
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 1초마다 ViewModel의 testUpdate를 호출하여 데이터 변경 테스트
      final viewModel = Provider.of<OfficeViewModel>(context, listen: false);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        viewModel.testUpdate();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Consumer 위젯을 사용하여 ViewModel의 변경 사항을 감지하고 UI를 다시 그림
    return Consumer<OfficeViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                ResourceDisplayWidget(
                  iconData: viewModel.dollarUiState.icon,
                  label: NumberDisplayUtils.formatNumber(viewModel.dollarUiState.value),
                  valueText: NumberDisplayUtils.formatChange(viewModel.dollarUiState.profitChange),
                ),
                ResourceDisplayWidget(
                  iconData: viewModel.codeUiState.icon,
                  label: NumberDisplayUtils.formatNumber(viewModel.codeUiState.value),
                  valueText: NumberDisplayUtils.formatChange(viewModel.codeUiState.profitChange),
                ),
                const Divider(),
                // 기존 화면의 나머지 부분
                Expanded(
                  child: child!,
                ),
              ],
            ),
          ),
        );
      },
      // child는 리빌드가 필요 없는 부분을 캐싱하여 성능을 최적화
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home,
              size: 100,
              color: Colors.green,
            ),
            SizedBox(height: 20),
            Text(
              '홈 화면',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 