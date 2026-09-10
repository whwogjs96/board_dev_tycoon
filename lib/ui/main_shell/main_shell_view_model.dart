import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/developer.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/payroll_policy.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/welfare_repository.dart';
import '../../domain/services/developer_trait_effect_calculator.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/services/offline_settlement_service.dart';
import '../../domain/services/production_flow_calculator.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import '../core/formatters/average_rate_formatter.dart';
import '../core/formatters/compact_number_formatter.dart';
import 'main_shell_ui_state.dart';

class MainShellViewModel extends ChangeNotifier {
  MainShellViewModel(
    this._gameSessionRepository,
    this._developerRepository,
    this._projectRepository,
    this._welfareRepository,
    this._welfareEffectCalculator,
    this._developerTraitEffectCalculator,
    this._gameLogService, {
    ProductionFlowCalculator? productionFlowCalculator,
  }) : _productionFlowCalculator = productionFlowCalculator {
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
  final ProductionFlowCalculator? _productionFlowCalculator;

  late final StreamSubscription<GameSessionState> _sessionSubscription;
  int _selectedIndex = 0;
  int _money = 0;
  int _netIncomeNumerator = 0;
  int _welfareScore = 0;
  int _payrollSalary = 0;
  int _payrollPeriodSeconds = defaultPayrollPeriodSeconds;
  HeaderRiskLevel _riskLevel = HeaderRiskLevel.stable;
  HeaderRiskType _riskType = HeaderRiskType.stable;
  String _riskLabel = '안정';
  String _riskDetailLabel = '위험 없음';
  int? _riskTargetTabIndex;
  List<GameLogUiModel> _logs = const [];
  String? _lastReadLogId;
  OfflineSettlementUiModel? _offlineSettlement;
  int _offlineSettlementSequence = 0;
  bool _welfareAutoDisableNotificationsEnabled = true;
  int _refreshVersion = 0;
  bool _isDisposed = false;

  int get selectedIndex => _selectedIndex;
  String get moneyLabel => _formatNumber(_money);
  String get netIncomeLabel => formatSignedAveragePerSecond(
    _netIncomeNumerator,
    periodSeconds: _payrollPeriodSeconds,
  );
  String get welfareScoreLabel => _formatNumber(_welfareScore);
  String get payrollExpenseLabel =>
      '-${formatAveragePerSecond(_payrollSalary, periodSeconds: _payrollPeriodSeconds)}';
  HeaderRiskLevel get riskLevel => _riskLevel;
  HeaderRiskType get riskType => _riskType;
  String get riskLabel => _riskLabel;
  String get riskDetailLabel => _riskDetailLabel;
  int? get riskTargetTabIndex => _riskTargetTabIndex;
  List<GameLogUiModel> get logs => _logs;
  int get logCount => _logs.length;
  bool get hasUnreadLogs =>
      _logs.isNotEmpty && _logs.first.id != _lastReadLogId;
  OfflineSettlementUiModel? get offlineSettlement => _offlineSettlement;
  bool get welfareAutoDisableNotificationsEnabled =>
      _welfareAutoDisableNotificationsEnabled;

  void addLog({
    required GameLogCategory category,
    required String title,
    required String message,
  }) {
    _gameLogService.add(category: category, title: title, message: message);
  }

  void showOfflineSettlement(OfflineSettlementResult result) {
    if (!_shouldShowOfflineSettlement(result)) {
      return;
    }
    _offlineSettlementSequence += 1;
    final settlement = _mapOfflineSettlement(result);
    _offlineSettlement = settlement;
    _gameLogService.add(
      category: GameLogCategory.company,
      title: '오프라인 정산',
      message:
          '${settlement.durationLabel} · 순변화 ${settlement.moneyDeltaLabel}',
    );
    notifyListeners();
  }

  void dismissOfflineSettlement() {
    if (_offlineSettlement == null) {
      return;
    }
    _offlineSettlement = null;
    notifyListeners();
  }

  void markLogsAsRead() {
    if (_logs.isEmpty || _lastReadLogId == _logs.first.id) {
      return;
    }
    _lastReadLogId = _logs.first.id;
    notifyListeners();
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
    final flow = await _productionFlow(session);
    final production = flow.producedCode;
    final maintenance = flow.maintenanceRequiredCode;
    final payrollSalary = flow.payrollSalary;
    final payrollPeriodSeconds = flow.payrollPeriodSeconds;
    final netIncomeNumerator = flow.netIncomeNumerator;
    final risk = _riskSummary(
      session,
      production: production,
      maintenance: maintenance,
      netIncomeNumerator: netIncomeNumerator,
      payrollPeriodSeconds: payrollPeriodSeconds,
    );

    if (_isDisposed || refreshVersion != _refreshVersion) {
      return;
    }
    final didChange =
        _money != session.money ||
        _netIncomeNumerator != netIncomeNumerator ||
        _welfareScore != session.welfareScore ||
        _payrollSalary != payrollSalary ||
        _payrollPeriodSeconds != payrollPeriodSeconds ||
        _riskLevel != risk.level ||
        _riskType != risk.type ||
        _riskLabel != risk.label ||
        _riskDetailLabel != risk.detailLabel ||
        _riskTargetTabIndex != risk.targetTabIndex ||
        !_sameLogs(_logs, session.gameLogs) ||
        _welfareAutoDisableNotificationsEnabled !=
            session.welfareAutoDisableNotificationsEnabled;
    if (!didChange) {
      return;
    }
    _money = session.money;
    _netIncomeNumerator = netIncomeNumerator;
    _welfareScore = session.welfareScore;
    _payrollSalary = payrollSalary;
    _payrollPeriodSeconds = payrollPeriodSeconds;
    _riskLevel = risk.level;
    _riskType = risk.type;
    _riskLabel = risk.label;
    _riskDetailLabel = risk.detailLabel;
    _riskTargetTabIndex = risk.targetTabIndex;
    _logs = List.unmodifiable(session.gameLogs.map(_mapLog));
    _welfareAutoDisableNotificationsEnabled =
        session.welfareAutoDisableNotificationsEnabled;
    notifyListeners();
  }

  Future<ProductionFlowSummary> _productionFlow(
    GameSessionState session,
  ) async {
    final calculator = _productionFlowCalculator;
    if (calculator != null) {
      return calculator.calculate(session);
    }
    final production = await _totalCodePerSecond(session);
    final maintenance = await _totalMaintenanceCodePerSecond(session);
    final maintainedCode = production.clamp(0, maintenance);
    final income = await _operatingIncome(session, maintainedCode, maintenance);
    final payrollSalary = await _totalPayrollSalary(session);
    final welfareExpense = await _welfareExpensePerSecond(session);
    return ProductionFlowSummary(
      producedCode: production,
      maintenanceRequiredCode: maintenance,
      maintainedCode: maintainedCode,
      projectInputCode: production - maintainedCode,
      potentialIncome: income,
      operatingIncome: income,
      payrollSalary: payrollSalary,
      welfareExpense: welfareExpense,
    );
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

  Future<int> _totalPayrollSalary(GameSessionState session) async {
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
    return totalSalary;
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

  _HeaderRiskSummary _riskSummary(
    GameSessionState session, {
    required int production,
    required int maintenance,
    required int netIncomeNumerator,
    required int payrollPeriodSeconds,
  }) {
    final resignationRiskDebts = session.payrollDebts.values.where(
      (debt) => debt.resignationCountdownSeconds > 0,
    );
    final resignationRiskCount = resignationRiskDebts.length;
    if (resignationRiskCount > 0) {
      final shortestCountdown = resignationRiskDebts
          .map((debt) => debt.resignationCountdownSeconds)
          .reduce((a, b) => a < b ? a : b);
      return _HeaderRiskSummary(
        level: HeaderRiskLevel.danger,
        type: HeaderRiskType.resignation,
        label: '퇴사 위험 $resignationRiskCount명',
        detailLabel: '최단 ${_formatDuration(shortestCountdown)}',
        targetTabIndex: 2,
      );
    }

    final payrollDebtCount = session.payrollDebts.values
        .where((debt) => debt.unpaidAmount > 0)
        .length;
    if (payrollDebtCount > 0) {
      final totalDebt = session.payrollDebts.values.fold<int>(
        0,
        (total, debt) => total + debt.unpaidAmount,
      );
      return _HeaderRiskSummary(
        level: HeaderRiskLevel.warning,
        type: HeaderRiskType.payrollDebt,
        label: '체불 $payrollDebtCount명',
        detailLabel: '${_formatNumber(totalDebt)}원 밀림',
        targetTabIndex: 2,
      );
    }

    if (netIncomeNumerator < 0) {
      return _HeaderRiskSummary(
        level: HeaderRiskLevel.danger,
        type: HeaderRiskType.deficit,
        label:
            '적자 ${formatAveragePerSecond(netIncomeNumerator.abs(), periodSeconds: payrollPeriodSeconds)}',
        detailLabel: '자금 감소 중',
        targetTabIndex: 3,
      );
    }

    if (maintenance > production) {
      final shortage = maintenance - production;
      return _HeaderRiskSummary(
        level: HeaderRiskLevel.warning,
        type: HeaderRiskType.maintenanceShortage,
        label: '유지 부족 ${_formatNumber(shortage)}/s',
        detailLabel: '운영 수익 감소',
        targetTabIndex: 0,
      );
    }

    return const _HeaderRiskSummary(
      level: HeaderRiskLevel.stable,
      type: HeaderRiskType.stable,
      label: '안정',
      detailLabel: '위험 없음',
      targetTabIndex: null,
    );
  }

  String _formatDuration(int seconds) {
    if (seconds < 60) {
      return '$seconds초';
    }
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    if (remainingSeconds == 0) {
      return '$minutes분';
    }
    return '$minutes분 $remainingSeconds초';
  }

  bool _shouldShowOfflineSettlement(OfflineSettlementResult result) {
    return result.didSettle &&
        (result.producedCode > 0 ||
            result.appliedCode > 0 ||
            result.operatingIncome > 0 ||
            result.payrollPaid > 0 ||
            result.payrollUnpaid > 0 ||
            result.welfarePaid > 0 ||
            result.disabledWelfareItemIds.isNotEmpty ||
            result.resignedDeveloperIds.isNotEmpty ||
            result.completedProject);
  }

  OfflineSettlementUiModel _mapOfflineSettlement(
    OfflineSettlementResult result,
  ) {
    final moneyDelta =
        result.operatingIncome - result.payrollPaid - result.welfarePaid;
    final hasWarning =
        result.payrollUnpaid > 0 ||
        result.disabledWelfareItemIds.isNotEmpty ||
        result.resignedDeveloperIds.isNotEmpty;
    return OfflineSettlementUiModel(
      id: '$_offlineSettlementSequence',
      durationLabel: _formatSettlementDuration(
        result.appliedElapsed,
        wasCapped: result.wasCapped,
      ),
      wasCapped: result.wasCapped,
      moneyDeltaLabel: _formatSignedNumber(moneyDelta),
      operatingIncomeLabel: '+${_formatNumber(result.operatingIncome)}',
      payrollPaidLabel: '-${_formatNumber(result.payrollPaid)}',
      welfarePaidLabel: '-${_formatNumber(result.welfarePaid)}',
      producedCodeLabel: _formatNumber(result.producedCode),
      appliedCodeLabel: _formatNumber(result.appliedCode),
      maintainedCodeLabel: _formatNumber(
        result.producedCode - result.appliedCode,
      ),
      payrollUnpaidLabel: _formatNumber(result.payrollUnpaid),
      disabledWelfareCountLabel: '${result.disabledWelfareItemIds.length}개',
      resignedDeveloperCountLabel: '${result.resignedDeveloperIds.length}명',
      completedProject: result.completedProject,
      hasWarning: hasWarning,
    );
  }

  String _formatSettlementDuration(
    Duration duration, {
    required bool wasCapped,
  }) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final label = switch ((hours, minutes)) {
      (0, 0) => '1분 미만',
      (0, _) => '$minutes분',
      (_, 0) => '$hours시간',
      _ => '$hours시간 $minutes분',
    };
    if (wasCapped) {
      return '$label까지만 정산됨';
    }
    return '$label 정산됨';
  }

  String _formatSignedNumber(int value) {
    final sign = value >= 0 ? '+' : '-';
    return '$sign${_formatNumber(value.abs())}';
  }

  String _formatNumber(int value) => formatCompactNumber(value);

  @override
  void dispose() {
    _isDisposed = true;
    _sessionSubscription.cancel();
    super.dispose();
  }
}

class _HeaderRiskSummary {
  const _HeaderRiskSummary({
    required this.level,
    required this.type,
    required this.label,
    required this.detailLabel,
    required this.targetTabIndex,
  });

  final HeaderRiskLevel level;
  final HeaderRiskType type;
  final String label;
  final String detailLabel;
  final int? targetTabIndex;
}
