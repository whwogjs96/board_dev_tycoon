import 'package:flutter/foundation.dart';

import '../../domain/models/developer.dart';
import '../../domain/models/developer_grade.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/use_cases/generate_developer_candidates_use_case.dart';
import 'developers_ui_state.dart';

class DevelopersViewModel extends ChangeNotifier {
  DevelopersViewModel(this._generateDeveloperCandidatesUseCase);

  final GenerateDeveloperCandidatesUseCase _generateDeveloperCandidatesUseCase;

  DevelopersUiState _state = const DevelopersUiState.initial();
  List<Developer> _candidates = const [];
  bool _isLoading = false;
  bool _isDisposed = false;

  DevelopersUiState get state => _state;

  Future<void> loadDevelopers({bool forceRefresh = false}) async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _state = DevelopersUiState(
      status: DevelopersStatus.loading,
      selectedGrade: _state.selectedGrade,
      selectedPart: _state.selectedPart,
    );
    _notifyListeners();

    try {
      _candidates = await _generateDeveloperCandidatesUseCase.execute(
        forceRefresh: forceRefresh,
      );
      _rebuildSuccessState();
    } on Object {
      _state = DevelopersUiState(
        status: DevelopersStatus.error,
        selectedGrade: _state.selectedGrade,
        selectedPart: _state.selectedPart,
        errorMessage: '개발자 데이터를 불러오지 못했습니다.',
      );
    } finally {
      _isLoading = false;
      _notifyListeners();
    }
  }

  Future<void> retry() => loadDevelopers(forceRefresh: true);

  void selectGrade(DeveloperGrade? grade) {
    if (_state.selectedGrade == grade) {
      return;
    }
    _state = DevelopersUiState(
      status: _state.status,
      candidates: _state.candidates,
      selectedGrade: grade,
      selectedPart: _state.selectedPart,
      errorMessage: _state.errorMessage,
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
      selectedGrade: _state.selectedGrade,
      selectedPart: part,
      errorMessage: _state.errorMessage,
    );
    if (_state.status == DevelopersStatus.success) {
      _rebuildSuccessState();
    }
    _notifyListeners();
  }

  void _rebuildSuccessState() {
    final grade = _state.selectedGrade;
    final part = _state.selectedPart;
    final candidates = _candidates
        .where((developer) => grade == null || developer.grade == grade)
        .where((developer) => part == null || developer.supports(part))
        .map(_mapDeveloper)
        .toList(growable: false);

    _state = DevelopersUiState(
      status: DevelopersStatus.success,
      candidates: List.unmodifiable(candidates),
      selectedGrade: grade,
      selectedPart: part,
    );
  }

  DeveloperListItemUiModel _mapDeveloper(Developer developer) {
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
      hireCostLabel: _formatNumber(developer.hireCost),
      traitLabels: List.unmodifiable(
        developer.traitIds.map((traitId) => _traitLabels[traitId] ?? traitId),
      ),
    );
  }

  String _partLabel(DeveloperPart part) {
    return switch (part) {
      DeveloperPart.android => 'Android',
      DeveloperPart.ios => 'iOS',
      DeveloperPart.web => '웹',
      DeveloperPart.server => '서버',
    };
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
    super.dispose();
  }

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }
}

const _traitLabels = <String, String>{
  'low_salary': '낮은 월급',
  'click_support': '클릭 지원',
  'app_progress': '앱 개발 가속',
  'web_progress': '웹 개발 가속',
  'server_progress': '서버 개발 가속',
  'equipment_enthusiast': '장비 애호가',
  'app_maintenance': '앱 유지보수',
  'ios_reward': 'iOS 전문성',
  'product_income': '서비스 수익화',
  'documentation_expert': '문서화 장인',
  'maintenance_efficiency': '유지 효율',
  'all_project_progress': '올라운드 개발',
  'cross_platform': '크로스 플랫폼',
  'operation_income': '운영 최적화',
  'cross_platform_master': '크로스 플랫폼 전문가',
};
