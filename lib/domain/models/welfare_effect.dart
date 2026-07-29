enum WelfareEffectType {
  developerCodePercent,
  payrollDebtSpeedPercent,
  candidateHighGradeChancePercent,
  clickCodePercent,
  resignationCountdownPercent,
  hireCapacity,
}

final class WelfareEffect {
  WelfareEffect({required this.type, required this.value}) {
    if (value <= 0) {
      throw ArgumentError.value(value, 'value', '복지 효과 값은 0보다 커야 합니다.');
    }
  }

  final WelfareEffectType type;
  final int value;
}
