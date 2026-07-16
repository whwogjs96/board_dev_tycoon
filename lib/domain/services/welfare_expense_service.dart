import 'dart:async';
import 'dart:math';

import '../models/welfare_item.dart';
import '../models/welfare_shutdown_priority.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/welfare_repository.dart';

class WelfareExpenseService {
  WelfareExpenseService(
    this._gameSessionRepository,
    this._welfareRepository, {
    this.tickInterval = const Duration(seconds: 1),
  });

  final GameSessionRepository _gameSessionRepository;
  final WelfareRepository _welfareRepository;
  final Duration tickInterval;

  Timer? _timer;
  bool _isTicking = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;

  void start() {
    if (_isDisposed || _timer != null) {
      return;
    }
    _timer = Timer.periodic(tickInterval, (_) {
      unawaited(tick());
    });
  }

  Future<WelfareExpenseResult> tick() async {
    if (_isDisposed || _isTicking) {
      return const WelfareExpenseResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.activeWelfareItemIds.isEmpty) {
        return const WelfareExpenseResult.skipped();
      }

      final items = await _activeWelfareItems();
      final upkeepCost = _totalUpkeepCost(items);
      if (upkeepCost <= 0) {
        return const WelfareExpenseResult.skipped();
      }

      final latestState = _gameSessionRepository.currentState;
      if (latestState.money >= upkeepCost) {
        _gameSessionRepository.save(
          latestState.copyWith(money: latestState.money - upkeepCost),
        );
        return WelfareExpenseResult(upkeepCost: upkeepCost, paid: upkeepCost);
      }

      final shutdown = _shutdownUntilAffordable(items, latestState.money);
      final paid = min(latestState.money, shutdown.remainingUpkeepCost);
      _gameSessionRepository.save(
        latestState.copyWith(
          money: latestState.money - paid,
          activeWelfareItemIds: shutdown.activeWelfareItemIds,
          welfareScore: shutdown.welfareScore,
        ),
      );
      return WelfareExpenseResult(
        upkeepCost: upkeepCost,
        paid: paid,
        disabledWelfareItemIds: shutdown.disabledWelfareItemIds,
      );
    } finally {
      _isTicking = false;
    }
  }

  Future<List<WelfareItem>> _activeWelfareItems() async {
    final state = _gameSessionRepository.currentState;
    final items = await _welfareRepository.getWelfareItems();
    return List.unmodifiable(
      items.where((item) => state.activeWelfareItemIds.contains(item.id)),
    );
  }

  _WelfareShutdownResult _shutdownUntilAffordable(
    List<WelfareItem> activeItems,
    int availableMoney,
  ) {
    final state = _gameSessionRepository.currentState;
    final activeWelfareItemIds = Set<String>.of(state.activeWelfareItemIds);
    final sortedItems = activeItems.toList(growable: false)
      ..sort(
        (a, b) => _compareShutdownOrder(a, b, state.welfareShutdownPriorities),
      );
    final disabledWelfareItemIds = <String>[];
    var remainingUpkeepCost = _totalUpkeepCost(activeItems);

    for (final item in sortedItems) {
      if (remainingUpkeepCost <= availableMoney) {
        break;
      }
      if (!activeWelfareItemIds.remove(item.id)) {
        continue;
      }
      disabledWelfareItemIds.add(item.id);
      remainingUpkeepCost -= item.upkeepCostPerSecond;
    }

    final welfareScore = activeItems.fold<int>(0, (total, item) {
      if (!activeWelfareItemIds.contains(item.id)) {
        return total;
      }
      return total + item.welfareScore;
    });

    return _WelfareShutdownResult(
      activeWelfareItemIds: activeWelfareItemIds,
      disabledWelfareItemIds: Set.unmodifiable(disabledWelfareItemIds),
      remainingUpkeepCost: remainingUpkeepCost,
      welfareScore: welfareScore,
    );
  }

  int _compareShutdownOrder(
    WelfareItem a,
    WelfareItem b,
    Map<String, WelfareShutdownPriority> priorities,
  ) {
    final priorityComparison =
        _priorityRank(
          priorities[a.id] ?? WelfareShutdownPriority.normal,
        ).compareTo(
          _priorityRank(priorities[b.id] ?? WelfareShutdownPriority.normal),
        );
    if (priorityComparison != 0) {
      return priorityComparison;
    }

    final upkeepComparison = b.upkeepCostPerSecond.compareTo(
      a.upkeepCostPerSecond,
    );
    if (upkeepComparison != 0) {
      return upkeepComparison;
    }
    return a.id.compareTo(b.id);
  }

  int _priorityRank(WelfareShutdownPriority priority) {
    return switch (priority) {
      WelfareShutdownPriority.early => 0,
      WelfareShutdownPriority.normal => 1,
      WelfareShutdownPriority.protected => 2,
    };
  }

  int _totalUpkeepCost(List<WelfareItem> items) {
    return items.fold<int>(0, (sum, item) => sum + item.upkeepCostPerSecond);
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}

class WelfareExpenseResult {
  const WelfareExpenseResult({
    required this.upkeepCost,
    required this.paid,
    this.disabledWelfareItemIds = const {},
  });

  const WelfareExpenseResult.skipped()
    : upkeepCost = 0,
      paid = 0,
      disabledWelfareItemIds = const {};

  final int upkeepCost;
  final int paid;
  final Set<String> disabledWelfareItemIds;

  bool get didPay => paid > 0;
  bool get didDisableWelfare => disabledWelfareItemIds.isNotEmpty;
}

class _WelfareShutdownResult {
  const _WelfareShutdownResult({
    required this.activeWelfareItemIds,
    required this.disabledWelfareItemIds,
    required this.remainingUpkeepCost,
    required this.welfareScore,
  });

  final Set<String> activeWelfareItemIds;
  final Set<String> disabledWelfareItemIds;
  final int remainingUpkeepCost;
  final int welfareScore;
}
