class OfflineEarnings {
  final int baseMoney;
  final int baseCode;
  final int moneyDelta;
  final int codeDelta;
  final Duration appliedDuration;

  const OfflineEarnings({
    required this.baseMoney,
    required this.baseCode,
    required this.moneyDelta,
    required this.codeDelta,
    required this.appliedDuration,
  });

  bool get hasReward => moneyDelta != 0 || codeDelta != 0;

  int get resultingMoney => baseMoney + moneyDelta;

  int get resultingCode => baseCode + codeDelta;
}
