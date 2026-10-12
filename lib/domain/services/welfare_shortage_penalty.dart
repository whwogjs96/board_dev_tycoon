import 'dart:math';

/// 재직 중 복지 부족분 1점당 코드 생산량 감소율.
const welfareShortagePenaltyPercentPerPoint = 5;

/// 재직 중 복지 부족으로 인한 최대 코드 생산량 감소율.
const maxWelfareShortagePenaltyPercent = 50;

/// 특성이 반영된 개발자 스트레스가 회사 복지 점수보다 높으면 코드 생산량 감소율을 반환한다.
int welfareShortagePenaltyPercent({
  required int stress,
  required int welfareScore,
}) {
  final shortage = stress - welfareScore;
  if (shortage <= 0) {
    return 0;
  }
  return min(
    shortage * welfareShortagePenaltyPercentPerPoint,
    maxWelfareShortagePenaltyPercent,
  );
}
