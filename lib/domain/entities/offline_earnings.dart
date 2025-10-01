class OfflineEarnings {
  final int moneyDelta;
  final int codeDelta;
  final Duration appliedDuration;

  const OfflineEarnings({
    required this.moneyDelta,
    required this.codeDelta,
    required this.appliedDuration,
  });

  factory OfflineEarnings.zero() => const OfflineEarnings(
    moneyDelta: 0,
    codeDelta: 0,
    appliedDuration: Duration.zero,
  );

  bool get hasReward => moneyDelta != 0 || codeDelta != 0;
}
