import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'office_viewmodel.dart';

class OfficeViewModelImpl extends OfficeViewModel {
  late int _currentMessageIndex;
  int _scrollCount = 0;
  final GlobalKey _marqueeKey = GlobalKey();
  double _scrollOffset = 0.0;
  double _textFlowWidth = 2.0;
  Timer? _scrollTimer;
  bool _isScrollingStarted = false;

  // 전광판에 표시될 메시지들
  final List<String> _messages = [
    "개발자들을 갈궈서 부자가 되어보세요!💰",
    "코딩은 인생의 유일한 해답입니다! 💻",
    "버그는 기능이 아닙니다! 🐛",
    "커피 없이는 코딩할 수 없어요! ☕",
    "스택 오버플로우는 개발자의 친구입니다! 📚",
    "깃 커밋 메시지는 명확하게! 📝",
    "테스트 코드는 생명입니다! 🧪",
    "리팩토링은 언제나 옳습니다! 🔧",
    "코드 리뷰는 필수입니다! 👀",
    "문서화는 미래의 나를 위한 선물입니다! 📖",
  ];

  OfficeViewModelImpl() {
    // 생성자에서 랜덤 초기값 설정
    _currentMessageIndex = Random().nextInt(_messages.length);
  }

  @override
  List<String> get messages => _messages;

  @override
  int get currentMessageIndex => _currentMessageIndex;

  @override
  int get scrollCount => _scrollCount;

  @override
  GlobalKey get marqueeKey => _marqueeKey;

  @override
  double get scrollOffset => _scrollOffset;

  @override
  double get textFlowWidth => _textFlowWidth;

  @override
  void startScrolling() {
    if (_isScrollingStarted) return;
    _isScrollingStarted = true;
    _scrollTimer?.cancel();
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      _scrollOffset -= _textFlowWidth;
      notifyListeners();
      final restartPosition = calculateScrollRestartPosition();
      if (_scrollOffset < restartPosition) {
        _scrollOffset = getMarqueeWidth();
        updateScrollCount(_scrollCount + 1);
        if (_scrollCount >= 2) {
          changeToRandomMessage();
          resetScrollCount();
        }
      }
    });
  }

  @override
  void stopScrolling() {
    _isScrollingStarted = false;
    _scrollTimer?.cancel();
  }

  @override
  void changeToRandomMessage() {
    _currentMessageIndex = Random().nextInt(_messages.length);
    notifyListeners();
  }

  @override
  void updateScrollCount(int count) {
    _scrollCount = count;
    notifyListeners();
  }

  @override
  void resetScrollCount() {
    _scrollCount = 0;
    notifyListeners();
  }

  @override
  double calculateScrollRestartPosition() {
    final textPainter = TextPainter(
      text: TextSpan(
        text: _messages[_currentMessageIndex],
        style: const TextStyle(
          color: Colors.green,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    
    textPainter.layout();
    final textWidth = textPainter.width;
    
    // 텍스트 너비 + 여유 공간(10)을 음수로 반환
    // 이렇게 하면 텍스트가 완전히 사라진 후에 재시작
    return -(textWidth + 10);
  }

  @override
  double getMarqueeWidth() {
    final RenderBox? renderBox = _marqueeKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      return renderBox.size.width - 16;
    }
    // 측정 실패 시 기본값 반환
    return 350.0;
  }

  @override
  void dispose() {
    stopScrolling();
    super.dispose();
  }
} 