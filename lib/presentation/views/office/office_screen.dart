import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/game/game_state_viewmodel.dart';
import '../../viewmodels/office/office_viewmodel.dart';
import '../../viewmodels/office/office_viewmodel_impl.dart';
import '../../widgets/resource_display_section.dart';
import '../../../core/constants/app_colors.dart';

class OfficeScreen extends StatefulWidget {
  const OfficeScreen({super.key});

  @override
  State<OfficeScreen> createState() => _OfficeScreenState();
}

class _OfficeScreenState extends State<OfficeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  Timer? _scrollTimer;
  double _scrollOffset = 0.0; // UI 애니메이션용 값
  double textFlowWidth = 2.0;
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

  void _startScrolling(OfficeViewModel officeViewModel) {
    if (_isScrollingStarted) return; // 이미 시작되었으면 중복 실행 방지

    _isScrollingStarted = true;
    _scrollTimer?.cancel();
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (mounted) {
        setState(() {
          _scrollOffset -= textFlowWidth; // 왼쪽으로 이동

          // 텍스트가 완전히 사라진 후에 위치 초기화
          final restartPosition = officeViewModel
              .calculateScrollRestartPosition();
          if (_scrollOffset < restartPosition) {
            _scrollOffset = officeViewModel.getMarqueeWidth();
            officeViewModel.updateScrollCount(officeViewModel.scrollCount + 1);

            // 2번 완료되면 다음 메시지로 변경
            if (officeViewModel.scrollCount >= 2) {
              officeViewModel.changeToRandomMessage();
              officeViewModel.resetScrollCount();
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollTimer?.cancel();
    super.dispose();
  }

  void _onTap() {
    final gameState = Provider.of<GameStateViewModel>(context, listen: false);
    gameState.addCode(1); // 탭할 때마다 코드 1씩 증가
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OfficeViewModel>(
      create: (_) => OfficeViewModelImpl(),
      builder: (context, child) {
        // Provider가 생성된 후 스크롤 시작
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final officeViewModel = Provider.of<OfficeViewModel>(
            context,
            listen: false,
          );
          _startScrolling(officeViewModel);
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
                // 전광판 텍스트
                Consumer<OfficeViewModel>(
                  builder: (context, officeViewModel, child) {
                    return IntrinsicHeight(
                      child: Container(
                        key: officeViewModel.marqueeKey,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // 전광판 아이콘 (고정 위치)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // 메시지 텍스트 (스크롤 애니메이션) - 고정된 공간에서만 스크롤
                            Expanded(
                              child: ClipRect(
                                child: Transform.translate(
                                  offset: Offset(_scrollOffset, 0),
                                  child: Text(
                                    key: _textKey,
                                    officeViewModel.messages[officeViewModel
                                        .currentMessageIndex],
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      fontFamily: 'monospace',
                                    ),
                                    softWrap: false,
                                    overflow: TextOverflow.visible,
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // 전광판 아이콘 (고정 위치)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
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
