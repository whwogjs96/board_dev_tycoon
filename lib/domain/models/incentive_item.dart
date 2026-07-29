class IncentiveItem {
  const IncentiveItem({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.durationSeconds,
    required this.developerCodePercent,
  }) : assert(cost > 0, '비용은 0보다 커야 합니다.'),
       assert(durationSeconds > 0, '지속 시간은 0보다 커야 합니다.'),
       assert(developerCodePercent > 0, '코드 생산량 보너스는 0보다 커야 합니다.');

  final String id;
  final String name;
  final String description;
  final int cost;
  final int durationSeconds;
  final int developerCodePercent;
}
