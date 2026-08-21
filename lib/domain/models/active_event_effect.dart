enum ActiveEventEffectType { clickCodePercent, developerCodePercent }

final class ActiveEventEffect {
  const ActiveEventEffect({required this.type, required this.value});

  final ActiveEventEffectType type;
  final int value;
}
