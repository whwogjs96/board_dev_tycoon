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

const activePlayWindow = Duration(seconds: 30);
const activePlayRequiredClicks = 10;

/// 최근 [activePlayWindow] 안의 클릭 시각. 판정에 필요한 최근 [activePlayRequiredClicks]개까지만 보관한다.
final class ActivePlayStats {
  const ActivePlayStats({this.recentClickTimes = const []});

  final List<DateTime> recentClickTimes;

  DateTime? get lastClickedAt =>
      recentClickTimes.isEmpty ? null : recentClickTimes.last;

  ActivePlayStats recordClick(DateTime now) {
    final times = [
      ...recentClickTimes.where((time) => _isWithinWindow(time, now)),
      now,
    ];
    final overflow = times.length - activePlayRequiredClicks;
    return ActivePlayStats(
      recentClickTimes: List.unmodifiable(
        overflow > 0 ? times.sublist(overflow) : times,
      ),
    );
  }

  /// 최근 30초 안에 클릭이 10회 이상이면 클릭 플레이 중이다.
  bool isActiveAt(DateTime now) {
    final count = recentClickTimes
        .where((time) => _isWithinWindow(time, now))
        .length;
    return count >= activePlayRequiredClicks;
  }

  static bool _isWithinWindow(DateTime time, DateTime now) {
    final elapsed = now.difference(time);
    return !elapsed.isNegative && elapsed <= activePlayWindow;
  }
}
