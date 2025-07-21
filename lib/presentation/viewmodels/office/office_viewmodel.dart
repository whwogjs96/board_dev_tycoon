import 'package:flutter/material.dart';

abstract class OfficeViewModel extends ChangeNotifier {
  // 전광판 메시지 관련
  List<String> get messages;
  int get currentMessageIndex;
  
  // 스크롤 카운트만 관리
  int get scrollCount;
  
  // 전광판 크기 측정용 키
  GlobalKey get marqueeKey;

  // 스크롤 애니메이션 상태
  double get scrollOffset;
  double get textFlowWidth;

  // 애니메이션 타이머 제어
  void startScrolling();
  void stopScrolling();

  // 메시지 변경
  void changeToRandomMessage();
  
  // 스크롤 카운트 업데이트
  void updateScrollCount(int count);
  
  // 스크롤 카운트 리셋
  void resetScrollCount();
  
  // 스크롤 재시작 위치 계산
  double calculateScrollRestartPosition();
  
  // 전광판 width 측정
  double getMarqueeWidth();
} 