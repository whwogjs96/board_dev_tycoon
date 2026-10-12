import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/developer.dart';
import '../../domain/models/developer_grade.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/models/developer_trait.dart';
import '../../domain/models/game_log_entry.dart';
import '../../domain/models/game_session_state.dart';
import '../../domain/models/payroll_policy.dart';
import '../../domain/models/payroll_priority.dart';
import '../../domain/models/welfare_effect.dart';
import '../../domain/repositories/developer_trait_repository.dart';
import '../../domain/repositories/developer_repository.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/services/welfare_effect_calculator.dart';
import '../../domain/services/welfare_shortage_penalty.dart';
import '../../domain/services/game_log_service.dart';
import '../../domain/use_cases/developer_employment_use_cases.dart';
import '../../domain/use_cases/generate_developer_candidates_use_case.dart';
import '../../domain/use_cases/incentive_use_case.dart';
import '../../domain/use_cases/repay_payroll_debt_use_case.dart';
import '../core/formatters/average_rate_formatter.dart';
import '../core/formatters/compact_number_formatter.dart';
import 'developers_ui_state.dart';

class DevelopersViewModel extends ChangeNotifier {
  DevelopersViewModel(
    this._generateDeveloperCandidatesUseCase,
    this._hireDeveloperUseCase,
    this._fireDeveloperUseCase,
    this._refreshDeveloperCandidatesUseCase,
    this._repayPayrollDebtUseCase,
    this._gameSessionRepository, {
    DeveloperTraitRepository? developerTraitRepository,
    DeveloperRepository? developerRepository,
    GameLogService? gameLogService,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
  }) : _developerTraitRepository = developerTraitRepository,
       _developerRepository = developerRepository,
       _gameLogService = gameLogService,
       _welfareEffectCalculator = welfareEffectCalculator,
       _session = _gameSessionRepository.currentState {
    _sessionSubscription = _gameSessionRepository.stateChanges.listen(
      _onSessionChanged,
    );
  }

  final GenerateDeveloperCandidatesUseCase _generateDeveloperCandidatesUseCase;
  final HireDeveloperUseCase _hireDeveloperUseCase;
  final FireDeveloperUseCase _fireDeveloperUseCase;
  final RefreshDeveloperCandidatesUseCase _refreshDeveloperCandidatesUseCase;
  final RepayPayrollDebtUseCase _repayPayrollDebtUseCase;
  final GameSessionRepository _gameSessionRepository;
  final DeveloperTraitRepository? _developerTraitRepository;
  final DeveloperRepository? _developerRepository;
  final GameLogService? _gameLogService;
  final WelfareEffectCalculator _welfareEffectCalculator;

  DevelopersUiState _state = const DevelopersUiState.initial();
  List<Developer> _candidates = const [];
  Map<String, Developer> _hiredDeveloperSnapshots = const {};
  Map<String, DeveloperTrait> _traitMap = const {};
  late GameSessionState _session;
  late final StreamSubscription<GameSessionState> _sessionSubscription;
  int _maxHireCount = 2;
  int _developerCodeBonusPercent = 0;
  int _effectRefreshVersion = 0;
  bool _isLoading = false;
  bool _isDisposed = false;

  DevelopersUiState get state => _state;

  Future<bool> loadDevelopers({
    bool forceRefresh = false,
    int refreshCost = 0,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    final keepCurrentContent =
        forceRefresh && _state.status == DevelopersStatus.success;
    try {
      if (keepCurrentContent) {
        _state = DevelopersUiState(
          status: DevelopersStatus.success,
          candidates: _state.candidates,
          hiredDevelopers: _state.hiredDevelopers,
          selectedGrade: _state.selectedGrade,
          selectedPart: _state.selectedPart,
          noticeMessage: _state.noticeMessage,
          refreshCostLabel: _formatNumber(
            _refreshDeveloperCandidatesUseCase.cost,
          ),
          canRefreshCandidates: _canRefreshCandidates,
          isRefreshing: true,
          showPayrollRiskOnly: _state.showPayrollRiskOnly,
          payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
          hireCapacityLabel: _hireCapacityLabel,
          isHireCapacityFull: _isHireCapacityFull,
        );
      } else {
        _state = DevelopersUiState(
          status: DevelopersStatus.loading,
          hiredDevelopers: _mapHiredDevelopers(),
          selectedGrade: _state.selectedGrade,
          selectedPart: _state.selectedPart,
          refreshCostLabel: _formatNumber(
            _refreshDeveloperCandidatesUseCase.cost,
          ),
          canRefreshCandidates: _canRefreshCandidates,
          showPayrollRiskOnly: _state.showPayrollRiskOnly,
          payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
          hireCapacityLabel: _hireCapacityLabel,
          isHireCapacityFull: _isHireCapacityFull,
        );
      }
      _notifyListeners();

      _candidates = await _generateDeveloperCandidatesUseCase.execute(
        forceRefresh: forceRefresh,
        refreshCost: refreshCost,
      );
      await _refreshTraits(forceRefresh: forceRefresh);
      await _refreshHiredDeveloperSnapshots();
      await _refreshEffectSummaries();
      _isLoading = false;
      _rebuildSuccessState();
      return true;
    } on Object catch (error) {
      _isLoading = false;
      if (keepCurrentContent) {
        _state = DevelopersUiState(
          status: DevelopersStatus.success,
          candidates: _state.candidates,
          hiredDevelopers: _state.hiredDevelopers,
          selectedGrade: _state.selectedGrade,
          selectedPart: _state.selectedPart,
          noticeMessage: error is CandidateRefreshFundsException
              ? '이력서를 다시 보려면 ${_formatNumber(error.cost)}원이 필요합니다.'
              : '개발자 데이터를 불러오지 못했습니다.',
          refreshCostLabel: _formatNumber(
            _refreshDeveloperCandidatesUseCase.cost,
          ),
          canRefreshCandidates: _canRefreshCandidates,
          showPayrollRiskOnly: _state.showPayrollRiskOnly,
          payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
          hireCapacityLabel: _hireCapacityLabel,
          isHireCapacityFull: _isHireCapacityFull,
        );
        return false;
      }
      _state = DevelopersUiState(
        status: DevelopersStatus.error,
        hiredDevelopers: _state.hiredDevelopers,
        selectedGrade: _state.selectedGrade,
        selectedPart: _state.selectedPart,
        errorMessage: '개발자 데이터를 불러오지 못했습니다.',
        refreshCostLabel: _formatNumber(
          _refreshDeveloperCandidatesUseCase.cost,
        ),
        canRefreshCandidates: _canRefreshCandidates,
        showPayrollRiskOnly: _state.showPayrollRiskOnly,
        payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
        hireCapacityLabel: _hireCapacityLabel,
        isHireCapacityFull: _isHireCapacityFull,
      );
      return false;
    } finally {
      _notifyListeners();
    }
  }

  Future<void> retry() => loadDevelopers(forceRefresh: true);

  Future<void> refreshCandidates() async {
    if (_isLoading) {
      return;
    }

    final cost = _refreshDeveloperCandidatesUseCase.cost;
    if (_gameSessionRepository.currentState.money < cost) {
      _setNotice('이력서를 다시 보려면 ${_formatNumber(cost)}원이 필요합니다.');
      return;
    }

    if (await loadDevelopers(forceRefresh: true, refreshCost: cost)) {
      _setNotice('이력서를 새로 받았습니다. -${_formatNumber(cost)}원');
    }
  }

  Future<HireDeveloperResult> hireDeveloper(String developerId) async {
    final developer = _candidates
        .where((candidate) => candidate.id == developerId)
        .firstOrNull;
    if (developer == null) {
      _setNotice('이미 사라진 후보입니다. 이력서를 새로고침하세요.');
      return const HireDeveloperResult(HireDeveloperStatus.notFound);
    }

    final result = await _hireDeveloperUseCase.executeDeveloper(
      developer,
      requireCandidate: true,
    );
    if (result.isHired) {
      _candidates = _candidates
          .where((candidate) => candidate.id != developer.id)
          .toList(growable: false);
      _setNotice('${developer.name} 개발자를 고용했습니다.');
      _gameLogService?.add(
        category: GameLogCategory.developer,
        title: '${developer.name} 고용',
        message:
            '${developer.grade.name.toUpperCase()}급 · ${developer.parts.map(_partLabel).join(', ')}',
      );
      _rebuildSuccessState();
      _notifyListeners();
      return result;
    }

    _setNotice(_hireFailureMessage(result));
    return result;
  }

  Future<FireDeveloperResult> fireDeveloper(String developerId) async {
    final developer =
        _session.hiredDevelopers[developerId] ??
        _hiredDeveloperSnapshots[developerId];
    final result = await _fireDeveloperUseCase.execute(developerId);
    final severance = result.severance;
    if (result.isFired) {
      final name = developer?.name ?? '개발자';
      _setNotice('개발자를 해고했습니다. 퇴직금 ${_formatNumber(severance)}원 지급');
      _gameLogService?.add(
        category: GameLogCategory.developer,
        title: '$name 해고',
        message: '퇴직금 ${_formatNumber(severance)}원을 지급했습니다.',
      );
      _rebuildSuccessState();
      _notifyListeners();
      return result;
    }
    _setNotice(_fireFailureMessage(result));
    return result;
  }

  void setPayrollPriority(String developerId, PayrollPriority priority) {
    final updated = _gameSessionRepository.transactSync((session) {
      final state = session.currentState;
      if (!state.isDeveloperHired(developerId)) {
        return false;
      }

      final currentPriority =
          state.payrollPriorities[developerId] ?? PayrollPriority.normal;
      if (currentPriority == priority) {
        return true;
      }

      final priorities = Map<String, PayrollPriority>.of(
        state.payrollPriorities,
      );
      if (priority == PayrollPriority.normal) {
        priorities.remove(developerId);
      } else {
        priorities[developerId] = priority;
      }
      session.save(
        state.copyWith(
          payrollPriorities: priorities,
          payrollDebtAllocationCredits: const {},
        ),
      );
      return true;
    });
    if (!updated) {
      _setNotice('재직 중인 개발자만 체불 우선순위를 설정할 수 있습니다.');
      return;
    }

    _setNotice('체불 우선순위를 변경했습니다.');
  }

  Future<RepayPayrollDebtResult> repayPayrollDebt(String developerId) async {
    final result = await _repayPayrollDebtUseCase.execute(developerId);
    final message = switch (result.status) {
      RepayPayrollDebtStatus.paid =>
        '밀린 월급 ${_formatNumber(result.paidAmount)}원을 지급했습니다.',
      RepayPayrollDebtStatus.noDebt => '밀린 월급이 없습니다.',
      RepayPayrollDebtStatus.notEnoughMoney => '보유 자금이 부족합니다.',
    };
    _setNotice(message);
    if (result.status == RepayPayrollDebtStatus.paid) {
      final developerName =
          _session.hiredDevelopers[developerId]?.name ?? '개발자';
      _gameLogService?.add(
        category: GameLogCategory.payroll,
        title: '$developerName 밀린 월급 지급',
        message: '${_formatNumber(result.paidAmount)}원을 지급했습니다.',
      );
    }
    return result;
  }

  void selectGrade(DeveloperGrade? grade) {
    if (_state.selectedGrade == grade) {
      return;
    }
    _state = DevelopersUiState(
      status: _state.status,
      candidates: _state.candidates,
      hiredDevelopers: _state.hiredDevelopers,
      selectedGrade: grade,
      selectedPart: _state.selectedPart,
      errorMessage: _state.errorMessage,
      noticeMessage: _state.noticeMessage,
      refreshCostLabel: _state.refreshCostLabel,
      canRefreshCandidates: _state.canRefreshCandidates,
      isRefreshing: _state.isRefreshing,
      showPayrollRiskOnly: _state.showPayrollRiskOnly,
      payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
      hireCapacityLabel: _hireCapacityLabel,
      isHireCapacityFull: _isHireCapacityFull,
    );
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    }
    _notifyListeners();
  }

  void selectPart(DeveloperPart? part) {
    if (_state.selectedPart == part) {
      return;
    }
    _state = DevelopersUiState(
      status: _state.status,
      candidates: _state.candidates,
      hiredDevelopers: _state.hiredDevelopers,
      selectedGrade: _state.selectedGrade,
      selectedPart: part,
      errorMessage: _state.errorMessage,
      noticeMessage: _state.noticeMessage,
      refreshCostLabel: _state.refreshCostLabel,
      canRefreshCandidates: _state.canRefreshCandidates,
      isRefreshing: _state.isRefreshing,
      showPayrollRiskOnly: _state.showPayrollRiskOnly,
      payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
      hireCapacityLabel: _hireCapacityLabel,
      isHireCapacityFull: _isHireCapacityFull,
    );
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    }
    _notifyListeners();
  }

  void setShowPayrollRiskOnly(bool value) {
    if (_state.showPayrollRiskOnly == value) {
      return;
    }
    _state = DevelopersUiState(
      status: _state.status,
      candidates: _state.candidates,
      hiredDevelopers: _state.hiredDevelopers,
      selectedGrade: _state.selectedGrade,
      selectedPart: _state.selectedPart,
      errorMessage: _state.errorMessage,
      noticeMessage: _state.noticeMessage,
      refreshCostLabel: _state.refreshCostLabel,
      canRefreshCandidates: _state.canRefreshCandidates,
      isRefreshing: _state.isRefreshing,
      showPayrollRiskOnly: value,
      payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
      hireCapacityLabel: _hireCapacityLabel,
      isHireCapacityFull: _isHireCapacityFull,
    );
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    }
    _notifyListeners();
  }

  Future<void> _refreshTraits({bool forceRefresh = false}) async {
    final repository = _developerTraitRepository;
    if (repository == null) {
      return;
    }
    final traits = await repository.getTraits(forceRefresh: forceRefresh);
    _traitMap = Map.unmodifiable({for (final trait in traits) trait.id: trait});
  }

  Future<void> _refreshHiredDeveloperSnapshots() async {
    final repository = _developerRepository;
    if (repository == null || _session.hiredDeveloperIds.isEmpty) {
      _hiredDeveloperSnapshots = _session.hiredDevelopers;
      return;
    }

    final snapshots = Map<String, Developer>.of(_session.hiredDevelopers);
    for (final developerId in _session.hiredDeveloperIds) {
      if (snapshots.containsKey(developerId)) {
        continue;
      }
      final developer = await repository.getDeveloperById(developerId);
      if (developer != null) {
        snapshots[developerId] = developer;
      }
    }
    _hiredDeveloperSnapshots = Map.unmodifiable(snapshots);
  }

  void _rebuildSuccessState() {
    final grade = _state.selectedGrade;
    final part = _state.selectedPart;
    final candidates = _candidates
        .where((developer) => grade == null || developer.grade == grade)
        .where((developer) => part == null || developer.supports(part))
        .map(_mapDeveloper)
        .toList(growable: false);

    final allHiredDevelopers = _mapHiredDevelopers();
    final payrollRiskDeveloperCount = allHiredDevelopers
        .where(_isPayrollRiskDeveloper)
        .length;
    final hiredDevelopers = _state.showPayrollRiskOnly
        ? allHiredDevelopers
              .where(_isPayrollRiskDeveloper)
              .toList(growable: false)
        : allHiredDevelopers;

    _state = DevelopersUiState(
      status: DevelopersStatus.success,
      candidates: List.unmodifiable(candidates),
      hiredDevelopers: List.unmodifiable(hiredDevelopers),
      selectedGrade: grade,
      selectedPart: part,
      noticeMessage: _state.noticeMessage,
      refreshCostLabel: _formatNumber(_refreshDeveloperCandidatesUseCase.cost),
      canRefreshCandidates: _canRefreshCandidates,
      showPayrollRiskOnly: _state.showPayrollRiskOnly,
      payrollRiskDeveloperCount: payrollRiskDeveloperCount,
      hireCapacityLabel: _hireCapacityLabel,
      isHireCapacityFull: _isHireCapacityFull,
    );
  }

  DeveloperListItemUiModel _mapDeveloper(Developer developer) {
    final disabledReason = _hireDisabledReason(developer);
    final fireDisabledReason = _fireDisabledReason(developer);
    final payrollDebt = _session.payrollDebts[developer.id];
    final payrollDebtAmount = payrollDebt?.unpaidAmount ?? 0;
    final currentSalary = _currentSalary(developer);
    final payrollDebtRatioPercent = _payrollDebtRatioPercent(
      payrollDebtAmount,
      currentSalary,
    );
    final resignationCountdownSeconds =
        payrollDebt?.resignationCountdownSeconds ?? 0;
    final resignationCountdownLabel = _resignationCountdownLabel(
      resignationCountdownSeconds,
    );
    final isHired = _session.isDeveloperHired(developer.id);
    final currentCodePerSecond = _currentCodePerSecond(developer);
    final currentStress = _currentStress(developer);
    final welfarePenaltyPercent = _welfareShortagePenaltyPercent(developer);
    return DeveloperListItemUiModel(
      id: developer.id,
      name: developer.name,
      gradeLabel: developer.grade.name.toUpperCase(),
      parts: List.unmodifiable(developer.parts.map(_partLabel)),
      codePerSecond: developer.codePerSecond,
      salary: developer.salary,
      stress: developer.stress,
      codePerSecondLabel: '${_formatNumber(developer.codePerSecond)} 코드/s',
      salaryLabel: _formatNumber(developer.salary),
      stressLabel: _formatNumber(developer.stress),
      currentCodePerSecond: currentCodePerSecond,
      currentSalary: currentSalary,
      currentStress: currentStress,
      currentCodePerSecondLabel: '${_formatNumber(currentCodePerSecond)} 코드/s',
      codeAdjustmentLabels: _codeAdjustmentLabels(developer),
      currentSalaryLabel: _formatNumber(currentSalary),
      currentPayrollCostPerSecondLabel: formatAveragePerSecond(
        currentSalary,
        periodSeconds: defaultPayrollPeriodSeconds,
      ),
      currentStressLabel: _formatNumber(currentStress),
      welfarePenaltyLabel: welfarePenaltyPercent > 0
          ? '복지 부족 ${_formatSignedPercent(-welfarePenaltyPercent)}'
          : null,
      welfareComparison: _welfareComparison(developer),
      hireCostLabel: _formatNumber(developer.hireCost),
      traits: List.unmodifiable(developer.traitIds.map(_mapTrait)),
      canHire: disabledReason == null,
      canFire: fireDisabledReason == null,
      isHired: isHired,
      payrollPriority:
          _session.payrollPriorities[developer.id] ?? PayrollPriority.normal,
      payrollPriorityLabel: _payrollPriorityLabel(
        _session.payrollPriorities[developer.id] ?? PayrollPriority.normal,
      ),
      payrollDebtAmount: payrollDebtAmount,
      payrollDebtLabel: _formatNumber(payrollDebtAmount),
      payrollDebtRatioPercent: payrollDebtRatioPercent,
      payrollDebtRatioLabel: '$payrollDebtRatioPercent%',
      payrollStatusLabel: _payrollStatusLabel(
        isHired: isHired,
        debtAmount: payrollDebtAmount,
        debtRatioPercent: payrollDebtRatioPercent,
        resignationCountdownSeconds: resignationCountdownSeconds,
      ),
      payrollStatusDescription: _payrollStatusDescription(
        isHired: isHired,
        debtAmount: payrollDebtAmount,
        resignationCountdownLabel: resignationCountdownLabel,
      ),
      payrollResignationCountdownLabel: resignationCountdownLabel,
      isPayrollResignationRisk: resignationCountdownSeconds > 0,
      canRepayPayrollDebt: payrollDebtAmount > 0 && _session.money > 0,
      disabledReason: disabledReason,
      fireDisabledReason: fireDisabledReason,
    );
  }

  List<DeveloperListItemUiModel> _mapHiredDevelopers() {
    final developers = _session.hiredDeveloperIds
        .map(
          (id) => _session.hiredDevelopers[id] ?? _hiredDeveloperSnapshots[id],
        )
        .whereType<Developer>()
        .map(_mapDeveloper)
        .toList(growable: false);
    developers.sort(_compareHiredDeveloperRisk);
    return List.unmodifiable(developers);
  }

  bool _isPayrollRiskDeveloper(DeveloperListItemUiModel developer) {
    return developer.payrollDebtAmount > 0 ||
        developer.isPayrollResignationRisk;
  }

  bool get _canRefreshCandidates {
    return _session.money >= _refreshDeveloperCandidatesUseCase.cost &&
        !_isLoading;
  }

  String? _hireDisabledReason(Developer developer) {
    if (_session.isDeveloperHired(developer.id)) {
      return '이미 고용한 개발자입니다.';
    }
    if (_isHireCapacityFull) {
      return '사무실 수용 인원이 부족합니다.';
    }
    if (_session.money < developer.hireCost) {
      return '고용 비용이 부족합니다.';
    }
    if (_session.welfareScore < _currentStress(developer)) {
      return '복지 점수가 부족합니다.';
    }
    return null;
  }

  String? _fireDisabledReason(Developer developer) {
    if (!_session.isDeveloperHired(developer.id)) {
      return '재직 중인 개발자가 아닙니다.';
    }
    // 표시용 예상 퇴직금. 실제 차감액은 FireDeveloperUseCase가 같은 기준으로 계산한다.
    final severance = _currentSalary(developer);
    if (_session.money < severance) {
      return '퇴직금 ${_formatNumber(severance)}원이 부족합니다.';
    }
    return null;
  }

  String _hireFailureMessage(HireDeveloperResult result) {
    return switch (result.status) {
      HireDeveloperStatus.hired => '${result.developer?.name ?? '개발자'} 고용 완료',
      HireDeveloperStatus.notFound => '후보를 찾지 못했습니다.',
      HireDeveloperStatus.alreadyHired => '이미 고용한 개발자입니다.',
      HireDeveloperStatus.notEnoughMoney => '고용 비용이 부족합니다.',
      HireDeveloperStatus.insufficientWelfare => '복지 점수가 부족합니다.',
      HireDeveloperStatus.officeFull => '사무실 수용 인원이 부족합니다.',
    };
  }

  String _fireFailureMessage(FireDeveloperResult result) {
    return switch (result.status) {
      FireDeveloperStatus.fired => '개발자를 해고했습니다.',
      FireDeveloperStatus.notHired => '재직 중인 개발자가 아닙니다.',
      FireDeveloperStatus.notEnoughMoney =>
        '퇴직금 ${_formatNumber(result.severance)}원이 부족합니다.',
    };
  }

  void _setNotice(String message) {
    _state = DevelopersUiState(
      status: _state.status,
      candidates: _state.candidates,
      hiredDevelopers: _state.hiredDevelopers,
      selectedGrade: _state.selectedGrade,
      selectedPart: _state.selectedPart,
      errorMessage: _state.errorMessage,
      noticeMessage: message,
      refreshCostLabel: _state.refreshCostLabel,
      canRefreshCandidates: _canRefreshCandidates,
      isRefreshing: _state.isRefreshing,
      showPayrollRiskOnly: _state.showPayrollRiskOnly,
      payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
      hireCapacityLabel: _hireCapacityLabel,
      isHireCapacityFull: _isHireCapacityFull,
    );
    _notifyListeners();
  }

  void _onSessionChanged(GameSessionState session) {
    _session = session;
    _syncAvailableHiredDeveloperSnapshots();
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    } else {
      _state = DevelopersUiState(
        status: _state.status,
        candidates: _state.candidates,
        hiredDevelopers: _mapHiredDevelopers(),
        selectedGrade: _state.selectedGrade,
        selectedPart: _state.selectedPart,
        errorMessage: _state.errorMessage,
        noticeMessage: _state.noticeMessage,
        refreshCostLabel: _formatNumber(
          _refreshDeveloperCandidatesUseCase.cost,
        ),
        canRefreshCandidates: _canRefreshCandidates,
        showPayrollRiskOnly: _state.showPayrollRiskOnly,
        payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
        hireCapacityLabel: _hireCapacityLabel,
        isHireCapacityFull: _isHireCapacityFull,
      );
    }
    _notifyListeners();
    unawaited(_refreshAsyncStateAndRebuild());
  }

  void _syncAvailableHiredDeveloperSnapshots() {
    if (_session.hiredDevelopers.isEmpty) {
      return;
    }
    _hiredDeveloperSnapshots = Map.unmodifiable({
      ..._hiredDeveloperSnapshots,
      ..._session.hiredDevelopers,
    });
  }

  Future<void> _refreshAsyncStateAndRebuild() async {
    await _refreshHiredDeveloperSnapshots();
    await _refreshEffectSummaries();
    if (_isDisposed) {
      return;
    }
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    } else {
      _state = DevelopersUiState(
        status: _state.status,
        candidates: _state.candidates,
        hiredDevelopers: _mapHiredDevelopers(),
        selectedGrade: _state.selectedGrade,
        selectedPart: _state.selectedPart,
        errorMessage: _state.errorMessage,
        noticeMessage: _state.noticeMessage,
        refreshCostLabel: _formatNumber(
          _refreshDeveloperCandidatesUseCase.cost,
        ),
        canRefreshCandidates: _canRefreshCandidates,
        showPayrollRiskOnly: _state.showPayrollRiskOnly,
        payrollRiskDeveloperCount: _state.payrollRiskDeveloperCount,
        hireCapacityLabel: _hireCapacityLabel,
        isHireCapacityFull: _isHireCapacityFull,
      );
    }
    _notifyListeners();
  }

  Future<void> _refreshEffectSummaries() async {
    final refreshVersion = ++_effectRefreshVersion;
    final expansion = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.hireCapacity,
    );
    final developerCodeBonusPercent = await _welfareEffectCalculator
        .totalPercent(WelfareEffectType.developerCodePercent);
    if (_isDisposed || refreshVersion != _effectRefreshVersion) {
      return;
    }
    _maxHireCount = 2 + expansion;
    _developerCodeBonusPercent = developerCodeBonusPercent;
  }

  String get _hireCapacityLabel =>
      '${_formatNumber(_session.hiredDeveloperIds.length)}/${_formatNumber(_maxHireCount)}';

  bool get _isHireCapacityFull =>
      _session.hiredDeveloperIds.length >= _maxHireCount;

  String _partLabel(DeveloperPart part) {
    return switch (part) {
      DeveloperPart.android => 'Android',
      DeveloperPart.ios => 'iOS',
      DeveloperPart.web => '웹',
      DeveloperPart.server => '서버',
    };
  }

  DeveloperTraitUiModel _mapTrait(String traitId) {
    final trait = _traitMap[traitId];
    if (trait == null) {
      return DeveloperTraitUiModel(
        id: traitId,
        name: traitId,
        description: '정의되지 않은 특성입니다.',
        effectLabels: const ['효과 없음'],
      );
    }
    return DeveloperTraitUiModel(
      id: trait.id,
      name: trait.name,
      description: trait.description,
      effectLabels: _traitEffectLabels(trait.effects),
    );
  }

  int _currentCodePerSecond(Developer developer) {
    final traitAdjusted = _applySignedPercent(
      developer.codePerSecond,
      _totalTraitEffect(developer, (effects) => effects.codeProductionPercent),
    );
    final penaltyAdjusted = applyPercentReduction(
      traitAdjusted,
      _welfareShortagePenaltyPercent(developer),
    );
    final welfareAdjusted = applyPercentBonus(
      penaltyAdjusted,
      _developerCodeBonusPercent,
    );
    return applyPercentBonus(
      welfareAdjusted,
      _activeDeveloperCodePercent(_session),
    );
  }

  /// 재직 중인 개발자에게만 적용한다. 후보는 복지가 부족하면 고용할 수 없다.
  int _welfareShortagePenaltyPercent(Developer developer) {
    if (!_session.isDeveloperHired(developer.id)) {
      return 0;
    }
    return welfareShortagePenaltyPercent(
      stress: _currentStress(developer),
      welfareScore: _session.welfareScore,
    );
  }

  int _currentSalary(Developer developer) {
    return _applySignedPercent(
      developer.salary,
      _totalTraitEffect(developer, (effects) => effects.salaryPercent),
    );
  }

  int _currentStress(Developer developer) {
    final stressBonus = _totalTraitEffect(
      developer,
      (effects) => effects.stressBonus,
    );
    return (developer.stress + stressBonus).clamp(0, 1 << 31);
  }

  List<String> _codeAdjustmentLabels(Developer developer) {
    final labels = <String>[];
    final traitCodePercent = _totalTraitEffect(
      developer,
      (effects) => effects.codeProductionPercent,
    );
    final incentivePercent = _activeDeveloperCodePercent(_session);
    final penaltyPercent = _welfareShortagePenaltyPercent(developer);
    if (traitCodePercent != 0) {
      labels.add('특성 ${_formatSignedPercent(traitCodePercent)}');
    }
    if (penaltyPercent != 0) {
      labels.add('복지 부족 ${_formatSignedPercent(-penaltyPercent)}');
    }
    if (_developerCodeBonusPercent != 0) {
      labels.add('복지/장비 ${_formatSignedPercent(_developerCodeBonusPercent)}');
    }
    if (incentivePercent != 0) {
      labels.add('인센티브 ${_formatSignedPercent(incentivePercent)}');
    }
    if (labels.isEmpty) {
      return const ['적용 보정 없음'];
    }
    return List.unmodifiable(labels);
  }

  WelfareComparisonUiModel _welfareComparison(Developer developer) {
    final requiredWelfare = _currentStress(developer);
    final currentWelfare = _session.welfareScore;
    final isEnough = currentWelfare >= requiredWelfare;
    final progress = requiredWelfare <= 0
        ? 1.0
        : (currentWelfare / requiredWelfare).clamp(0.0, 1.0);
    final gap = (currentWelfare - requiredWelfare).abs();
    return WelfareComparisonUiModel(
      currentWelfareLabel: _formatNumber(currentWelfare),
      requiredWelfareLabel: _formatNumber(requiredWelfare),
      message: isEnough
          ? '복지 충분 · 여유 ${_formatNumber(gap)}'
          : '복지 ${_formatNumber(gap)} 부족',
      progress: progress,
      isEnough: isEnough,
    );
  }

  int _totalTraitEffect(
    Developer developer,
    int Function(DeveloperTraitEffects effects) selector,
  ) {
    var total = 0;
    for (final traitId in developer.traitIds) {
      final trait = _traitMap[traitId];
      if (trait == null) {
        continue;
      }
      total += selector(trait.effects);
    }
    return total;
  }

  int _activeDeveloperCodePercent(GameSessionState state) {
    var total = 0;
    for (final active in state.activeIncentives.values) {
      final item = incentiveItemById(active.id);
      if (item == null) {
        continue;
      }
      total += item.developerCodePercent;
    }
    return total;
  }

  int _applySignedPercent(int base, int percent) {
    if (percent >= 0) {
      return applyPercentBonus(base, percent);
    }
    return applyPercentReduction(base, -percent);
  }

  List<String> _traitEffectLabels(DeveloperTraitEffects effects) {
    final labels = <String>[
      if (effects.codeProductionPercent != 0)
        '개발자 코드 ${_formatSignedPercent(effects.codeProductionPercent)}',
      if (effects.salaryPercent != 0)
        '월급 ${_formatSignedPercent(effects.salaryPercent)}',
      if (effects.stressBonus != 0)
        '필요 복지 점수 ${_formatSignedNumber(effects.stressBonus)}',
      if (effects.clickCodePercent != 0)
        '클릭 코드 ${_formatSignedPercent(effects.clickCodePercent)}',
      if (effects.maintenanceCodeReductionPercent != 0)
        '운영 유지 코드 -${_formatNumber(effects.maintenanceCodeReductionPercent.abs())}%',
      if (effects.operatingIncomePercent != 0)
        '운영 수익 ${_formatSignedPercent(effects.operatingIncomePercent)}',
    ];
    if (labels.isEmpty) {
      return const ['효과 없음'];
    }
    return List.unmodifiable(labels);
  }

  String _formatSignedPercent(int value) {
    final sign = value > 0 ? '+' : '-';
    return '$sign${_formatNumber(value.abs())}%';
  }

  String _formatSignedNumber(int value) {
    final sign = value > 0 ? '+' : '-';
    return '$sign${_formatNumber(value.abs())}';
  }

  String _payrollPriorityLabel(PayrollPriority priority) {
    return switch (priority) {
      PayrollPriority.early => '먼저 체불',
      PayrollPriority.normal => '기본',
      PayrollPriority.protected => '보호',
    };
  }

  int _payrollDebtRatioPercent(int debtAmount, int salary) {
    if (debtAmount <= 0 || salary <= 0) {
      return 0;
    }
    return debtAmount * 100 ~/ salary;
  }

  String _resignationCountdownLabel(int seconds) {
    if (seconds <= 0) {
      return '';
    }
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '퇴사까지 ${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _payrollStatusLabel({
    required bool isHired,
    required int debtAmount,
    required int debtRatioPercent,
    required int resignationCountdownSeconds,
  }) {
    if (!isHired) {
      return '고용 전';
    }
    if (resignationCountdownSeconds > 0 || debtRatioPercent >= 200) {
      return '퇴사 위험';
    }
    if (debtAmount > 0) {
      return '체불 누적 중';
    }
    return '정상 지급 중';
  }

  String _payrollStatusDescription({
    required bool isHired,
    required int debtAmount,
    required String resignationCountdownLabel,
  }) {
    if (!isHired) {
      return '고용하면 초당 인건비가 지속 차감됩니다.';
    }
    if (resignationCountdownLabel.isNotEmpty) {
      return resignationCountdownLabel;
    }
    if (debtAmount > 0) {
      return '밀린 월급 지급으로 체불을 줄일 수 있습니다.';
    }
    return '현재 밀린 월급이 없습니다.';
  }

  String _formatNumber(int value) => formatCompactNumber(value);

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_sessionSubscription.cancel());
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
}

int _compareHiredDeveloperRisk(
  DeveloperListItemUiModel a,
  DeveloperListItemUiModel b,
) {
  final resignationRisk = _riskRank(b).compareTo(_riskRank(a));
  if (resignationRisk != 0) {
    return resignationRisk;
  }
  final debtRatio = b.payrollDebtRatioPercent.compareTo(
    a.payrollDebtRatioPercent,
  );
  if (debtRatio != 0) {
    return debtRatio;
  }
  return a.name.compareTo(b.name);
}

int _riskRank(DeveloperListItemUiModel developer) {
  if (developer.isPayrollResignationRisk) {
    return 2;
  }
  if (developer.payrollDebtAmount > 0) {
    return 1;
  }
  return 0;
}
