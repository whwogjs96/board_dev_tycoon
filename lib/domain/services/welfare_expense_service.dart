import 'dart:async';
import 'dart:math';

import '../models/welfare_item.dart';
import '../models/game_session_state.dart';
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

  final _notificationController =
      StreamController<WelfareExpenseNotification>.broadcast();
  Timer? _timer;
  bool _isTicking = false;
  bool _isDisposed = false;

  bool get isRunning => _timer != null;
  GameSessionRepository get sessionRepository => _gameSessionRepository;
  bool get isDisposed => _isDisposed;
  Stream<WelfareExpenseNotification> get notifications =>
      _notificationController.stream;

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

      return await _apply(elapsedSeconds: tickInterval.inSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<WelfareExpenseResult> settle(Duration elapsed) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || _isTicking || elapsedSeconds <= 0) {
      return const WelfareExpenseResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.activeWelfareItemIds.isEmpty) {
        return const WelfareExpenseResult.skipped();
      }

      return await _apply(elapsedSeconds: elapsedSeconds);
    } finally {
      _isTicking = false;
    }
  }

  Future<WelfareExpenseResult> settleWithReserve(
    Duration elapsed, {
    required int reserveMoney,
  }) async {
    final elapsedSeconds = elapsed.inSeconds;
    if (_isDisposed || _isTicking || elapsedSeconds <= 0) {
      return const WelfareExpenseResult.skipped();
    }

    _isTicking = true;
    try {
      final state = _gameSessionRepository.currentState;
      if (state.activeWelfareItemIds.isEmpty) {
        return const WelfareExpenseResult.skipped();
      }

      return await _apply(
        elapsedSeconds: elapsedSeconds,
        reserveMoney: reserveMoney,
      );
    } finally {
      _isTicking = false;
    }
  }

  Future<WelfareExpenseResult> _apply({
    required int elapsedSeconds,
    int reserveMoney = 0,
  }) async {
    final result = await _gameSessionRepository.transact(
      (session) => applyTo(
        session,
        elapsedSeconds: elapsedSeconds,
        reserveMoney: reserveMoney,
      ),
      isCancelled: () => _isDisposed,
      onCancelled: () => const WelfareExpenseResult.skipped(),
    );
    notifyCommitted(result);
    return result;
  }

  Future<WelfareExpenseResult> applyTo(
    GameSessionTransaction session, {
    required int elapsedSeconds,
    int reserveMoney = 0,
  }) async {
    final latestState = session.currentState;
    final items = await _activeWelfareItems(latestState);
    final upkeepCostPerSecond = _totalUpkeepCost(items);
    final upkeepCost = upkeepCostPerSecond * elapsedSeconds;
    if (upkeepCost <= 0) {
      return const WelfareExpenseResult.skipped();
    }

    final protectedMoney = max(0, reserveMoney);
    if (latestState.money >= upkeepCost + protectedMoney) {
      session.save(latestState.copyWith(money: latestState.money - upkeepCost));
      return WelfareExpenseResult(upkeepCost: upkeepCost, paid: upkeepCost);
    }

    final shutdown = _shutdownUntilAffordable(
      latestState,
      items,
      latestState.money,
      elapsedSeconds: elapsedSeconds,
      reserveMoney: protectedMoney,
    );
    final spendableMoney = max(0, latestState.money - protectedMoney);
    final paid = min(spendableMoney, shutdown.remainingUpkeepCost);
    session.save(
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
      disabledItems: items
          .where((item) => shutdown.disabledWelfareItemIds.contains(item.id))
          .toList(growable: false),
    );
  }

  Future<List<WelfareItem>> _activeWelfareItems(GameSessionState state) async {
    final items = await _welfareRepository.getWelfareItems();
    return List.unmodifiable(
      items.where((item) => state.activeWelfareItemIds.contains(item.id)),
    );
  }

  _WelfareShutdownResult _shutdownUntilAffordable(
    GameSessionState state,
    List<WelfareItem> activeItems,
    int availableMoney, {
    required int elapsedSeconds,
    required int reserveMoney,
  }) {
    final activeWelfareItemIds = Set<String>.of(state.activeWelfareItemIds);
    final sortedItems = activeItems.toList(growable: false)
      ..sort(
        (a, b) => _compareShutdownOrder(a, b, state.welfareShutdownPriorities),
      );
    final disabledWelfareItemIds = <String>[];
    var remainingUpkeepCost = _totalUpkeepCost(activeItems) * elapsedSeconds;

    for (final item in sortedItems) {
      if (remainingUpkeepCost + reserveMoney <= availableMoney) {
        break;
      }
      if (!activeWelfareItemIds.remove(item.id)) {
        continue;
      }
      disabledWelfareItemIds.add(item.id);
      remainingUpkeepCost -= item.upkeepCostPerSecond * elapsedSeconds;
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

  void notifyCommitted(WelfareExpenseResult result) {
    _notifyDisabledWelfare(result.disabledWelfareItemIds, result.disabledItems);
  }

  void _notifyDisabledWelfare(
    Set<String> disabledWelfareItemIds,
    List<WelfareItem> activeItems,
  ) {
    if (_isDisposed || disabledWelfareItemIds.isEmpty) {
      return;
    }

    final activeItemsById = {for (final item in activeItems) item.id: item};
    final disabledItems = disabledWelfareItemIds
        .map((id) {
          final item = activeItemsById[id];
          if (item == null) {
            return null;
          }
          return DisabledWelfareItem(
            id: item.id,
            name: item.name,
            upkeepCostPerSecond: item.upkeepCostPerSecond,
          );
        })
        .nonNulls
        .toList(growable: false);
    if (disabledItems.isEmpty) {
      return;
    }

    _notificationController.add(
      WelfareExpenseNotification(disabledWelfareItems: disabledItems),
    );
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
    unawaited(_notificationController.close());
  }
}

class WelfareExpenseNotification {
  const WelfareExpenseNotification({required this.disabledWelfareItems});

  final List<DisabledWelfareItem> disabledWelfareItems;

  bool get didDisableWelfare => disabledWelfareItems.isNotEmpty;
}

class DisabledWelfareItem {
  const DisabledWelfareItem({
    required this.id,
    required this.name,
    required this.upkeepCostPerSecond,
  });

  final String id;
  final String name;
  final int upkeepCostPerSecond;
}

class WelfareExpenseResult {
  const WelfareExpenseResult({
    required this.upkeepCost,
    required this.paid,
    this.disabledWelfareItemIds = const {},
    this.disabledItems = const [],
  });

  const WelfareExpenseResult.skipped()
    : upkeepCost = 0,
      paid = 0,
      disabledItems = const [],
      disabledWelfareItemIds = const {};

  final int upkeepCost;
  final int paid;
  final Set<String> disabledWelfareItemIds;
  final List<WelfareItem> disabledItems;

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
