final class PendingActiveEvent {
  const PendingActiveEvent({
    required this.definitionId,
    required this.createdAt,
    required this.expiresAt,
  });

  final String definitionId;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now);
}

final class ActiveEvent {
  const ActiveEvent({
    required this.definitionId,
    required this.startedAt,
    required this.endsAt,
  });

  final String definitionId;
  final DateTime startedAt;
  final DateTime endsAt;

  bool isExpiredAt(DateTime now) => !endsAt.isAfter(now);
}

final class ActivePlayStats {
  const ActivePlayStats({this.recentClickCount = 0, this.lastClickedAt});

  final int recentClickCount;
  final DateTime? lastClickedAt;

  ActivePlayStats recordClick(
    DateTime now, {
    Duration activeWindow = const Duration(seconds: 30),
  }) {
    final last = lastClickedAt;
    if (last == null || now.difference(last) > activeWindow) {
      return ActivePlayStats(recentClickCount: 1, lastClickedAt: now);
    }
    return ActivePlayStats(
      recentClickCount: recentClickCount + 1,
      lastClickedAt: now,
    );
  }

  bool isActiveAt(
    DateTime now, {
    Duration activeWindow = const Duration(seconds: 30),
    int requiredClicks = 10,
  }) {
    final last = lastClickedAt;
    if (last == null || recentClickCount < requiredClicks) {
      return false;
    }
    return now.difference(last) <= activeWindow;
  }
}
