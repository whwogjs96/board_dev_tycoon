import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/developer.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../../domain/services/developer_trait_effect_calculator.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import 'main_shell_ui_state.dart';

class MainShellViewModel extends ChangeNotifier {
  MainShellViewModel(
    this._gameSessionRepository,
    this._developerRepository,
    this._projectRepository,
    this._welfareRepository,
    this._welfareEffectCalculator,
    this._developerTraitEffectCalculator,
    this._gameLogService,
  ) {
    final session = _gameSessionRepository.currentState;
    _money = session.money;
    _welfareScore = session.welfareScore;
    _logs = List.unmodifiable(session.gameLogs.map(_mapLog));
    _welfareAutoDisableNotificationsEnabled =
        session.welfareAutoDisableNotificationsEnabled;
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
    unawaited(_refreshEconomy(session));
  }

  final GameSessionRepository _gameSessionRepository;
  final DeveloperRepository _developerRepository;
  final ProjectRepository _projectRepository;
  final WelfareRepository _welfareRepository;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final GameLogService _gameLogService;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  int _selectedIndex = 0;
  int _money = 0;
  int _netIncome = 0;
  int _welfareScore = 0;
  int _payrollExpense = 0;
  List<GameLogUiModel> _logs = const [];
  bool _welfareAutoDisableNotificationsEnabled = true;
  int _refreshVersion = 0;
  bool _isDisposed = false;

  int get selectedIndex => _selectedIndex;
  String get moneyLabel => _formatNumber(_money);
  String get netIncomeLabel => _formatSignedPerSecond(_netIncome);
  String get welfareScoreLabel => _formatNumber(_welfareScore);
  String get payrollExpenseLabel => '-${_formatNumber(_payrollExpense)}/s';
  List<GameLogUiModel> get logs => _logs;
  int get logCount => _logs.length;
  bool get welfareAutoDisableNotificationsEnabled =>
      _welfareAutoDisableNotificationsEnabled;

  void addLog({
    required GameLogCategory category,
    required String title,
    required String message,
  }) {
    _gameLogService.add(category: category, title: title, message: message);
  }

  void selectTab(int index) {
    if (_selectedIndex == index) {
      return;
    }
    _selectedIndex = index;
    notifyListeners();
  }

  void _onSessionChanged(GameSessionState session) {
    unawaited(_refreshEconomy(session));
  }

  Future<void> _refreshEconomy(GameSessionState session) async {
    final refreshVersion = ++_refreshVersion;
    final production = await _totalCodePerSecond(session);
    final maintenance = await _totalMaintenanceCodePerSecond(session);
    final maintainedCode = production.clamp(0, maintenance);
    final income = await _operatingIncome(session, maintainedCode, maintenance);
    final payrollExpense = await _payrollExpensePerSecond(session);
    final welfareExpense = await _welfareExpensePerSecond(session);
    final netIncome = income - payrollExpense - welfareExpense;

    if (_isDisposed || refreshVersion != _refreshVersion) {
      return;
    }
    final didChange =
        _money != session.money ||
        _netIncome != netIncome ||
        _welfareScore != session.welfareScore ||
        _payrollExpense != payrollExpense ||
        !_sameLogs(_logs, session.gameLogs) ||
        _welfareAutoDisableNotificationsEnabled !=
            session.welfareAutoDisableNotificationsEnabled;
    if (!didChange) {
      return;
    }
    _money = session.money;
    _netIncome = netIncome;
    _welfareScore = session.welfareScore;
    _payrollExpense = payrollExpense;
    _logs = List.unmodifiable(session.gameLogs.map(_mapLog));
    _welfareAutoDisableNotificationsEnabled =
        session.welfareAutoDisableNotificationsEnabled;
    notifyListeners();
  }

  bool _sameLogs(List<GameLogUiModel> logs, List<GameLogEntry> entries) {
    if (logs.length != entries.length) {
      return false;
    }
    for (var index = 0; index < logs.length; index += 1) {
      if (logs[index].id != entries[index].id) {
        return false;
      }
    }
    return true;
  }

  GameLogUiModel _mapLog(GameLogEntry entry) {
    return GameLogUiModel(
      id: entry.id,
      category: entry.category,
      title: entry.title,
      message: entry.message,
      timeLabel: _formatLogTime(entry.createdAt),
    );
  }

  String _formatLogTime(DateTime createdAt) {
    final local = createdAt.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<int> _totalCodePerSecond(GameSessionState session) async {
    var total = 0;
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      total += await _developerTraitEffectCalculator.codePerSecondFor(
        developer,
      );
    }
    final bonusPercent = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.developerCodePercent,
    );
    return applyPercentBonus(total, bonusPercent);
  }

  Future<int> _totalMaintenanceCodePerSecond(GameSessionState session) async {
    if (session.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(session);
    var total = 0;
    for (final product in products) {
      final count = session.runningProductCount(product.id);
      if (count <= 0) {
        continue;
      }
      total += product.maintenanceCodePerSecond * count;
    }
    final reductionPercent = await _developerTraitEffectCalculator
        .totalMaintenanceCodeReductionPercent(hiredDevelopers);
    return applyPercentReduction(total, reductionPercent);
  }

  Future<int> _operatingIncome(
    GameSessionState session,
    int maintainedCode,
    int maintenance,
  ) async {
    if (session.runningProductCounts.isEmpty) {
      return 0;
    }
    final products = await _projectRepository.getProductProjects();
    final hiredDevelopers = await _hiredDevelopers(session);
    var potentialIncome = 0;
    for (final product in products) {
      final count = session.runningProductCount(product.id);
      if (count <= 0) {
        continue;
      }
      potentialIncome += product.incomePerSecond * count;
    }
    final incomeBonusPercent = await _developerTraitEffectCalculator
        .totalOperatingIncomePercent(hiredDevelopers);
    potentialIncome = applyPercentBonus(potentialIncome, incomeBonusPercent);
    if (maintenance <= 0 || maintainedCode >= maintenance) {
      return potentialIncome;
    }
    return potentialIncome * maintainedCode ~/ maintenance;
  }

  Future<int> _payrollExpensePerSecond(GameSessionState session) async {
    var totalSalary = 0;
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      totalSalary += await _developerTraitEffectCalculator.salaryFor(developer);
    }
    return totalSalary ~/ 60;
  }

  Future<List<Developer>> _hiredDevelopers(GameSessionState session) async {
    final result = <Developer>[];
    for (final developerId in session.hiredDeveloperIds) {
      final developer =
          session.hiredDevelopers[developerId] ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer != null) {
        result.add(developer);
      }
    }
    return result;
  }

  Future<int> _welfareExpensePerSecond(GameSessionState session) async {
    if (session.activeWelfareItemIds.isEmpty) {
      return 0;
    }
    final items = await _welfareRepository.getWelfareItems();
    var total = 0;
    for (final item in items) {
      if (session.activeWelfareItemIds.contains(item.id)) {
        total += item.upkeepCostPerSecond;
      }
    }
    return total;
  }

  String _formatSignedPerSecond(int value) {
    final sign = value >= 0 ? '+' : '-';
    return '$sign${_formatNumber(value.abs())}/s';
  }

  String _formatNumber(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionSubscription.cancel();
    super.dispose();
  }
}
