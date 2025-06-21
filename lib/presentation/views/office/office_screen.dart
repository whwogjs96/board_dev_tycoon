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

class _OfficeScreenState extends State<OfficeScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // initState에서 context를 안전하게 사용하기 위함
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 1초마다 ViewModel의 testUpdate를 호출하여 데이터 변경 테스트
      final viewModel = Provider.of<OfficeViewModel>(context, listen: false);
      // _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      //   viewModel.testUpdate();
      // });
    });
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _onTap() {
    final officeViewModel = Provider.of<OfficeViewModel>(context, listen: false);
    officeViewModel.incrementCode();
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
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
                  child: Listener(
                    onPointerDown: (_) => _onTap(),
                    behavior: HitTestBehavior.opaque, // 투명한 영역도 탭을 감지하도록 설정
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // 사용 가능한 너비의 50%를 이미지 크기로 사용
                        final imageSize = constraints.maxWidth * 0.5;
                        return Center(
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: Image.asset(
                              'assets/splash_icon.png',
                              width: imageSize,
                              height: imageSize,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
} 