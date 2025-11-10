import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/game/game_state_viewmodel.dart';
import '../../viewmodels/office/office_viewmodel.dart';
import '../../viewmodels/office/office_viewmodel_impl.dart';
import '../../widgets/resource_display_section.dart';
import '../../../core/constants/app_colors.dart';
import 'office_marquee_widget.dart';

class OfficeScreen extends StatefulWidget {
  const OfficeScreen({super.key});

  @override
  State<OfficeScreen> createState() => _OfficeScreenState();
}

class _OfficeScreenState extends State<OfficeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  final GlobalKey _textKey = GlobalKey(); // 텍스트 크기 측정용
  bool _isScrollingStarted = false; // 스크롤 시작 여부 체크

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    // ViewModel의 stopScrolling은 자동 dispose에서 호출됨
    super.dispose();
  }

  void _onTap() {
    final gameState = Provider.of<GameStateViewModel>(context, listen: false);
    final currentIncrease = gameState.codeChange;
    final percentIncrease = (currentIncrease / 100).floor();
    final tapIncrement = percentIncrease < 1 ? 1 : percentIncrease;
    gameState.addCode(tapIncrement); // 현재 증가치의 1%를 최소 1만큼 증가
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OfficeViewModel>(
      create: (_) => OfficeViewModelImpl(),
      builder: (context, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final officeViewModel = Provider.of<OfficeViewModel>(
            context,
            listen: false,
          );
          if (!_isScrollingStarted) {
            officeViewModel.startScrolling();
            _isScrollingStarted = true;
          }
        });
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight),
            child: AppBar(
              title: const Text(
                '사무실',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              backgroundColor: AppColors.background,
              elevation: 0,
              iconTheme: const IconThemeData(color: AppColors.textPrimary),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                const ResourceDisplaySection(),
                Consumer<OfficeViewModel>(
                  builder: (context, officeViewModel, child) {
                    return OfficeMarqueeWidget(
                      officeViewModel: officeViewModel,
                      scrollOffset: officeViewModel.scrollOffset,
                      textKey: _textKey,
                      textFlowWidth: officeViewModel.textFlowWidth,
                    );
                  },
                ),
                Expanded(
                  child: Listener(
                    onPointerDown: (_) => _onTap(),
                    behavior: HitTestBehavior.opaque,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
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
