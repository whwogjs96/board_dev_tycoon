import '../../domain/models/developer_grade.dart';
import '../../domain/models/developer_part.dart';
import '../../domain/models/payroll_priority.dart';

enum DevelopersStatus { initial, loading, success, error }

class DevelopersUiState {
  const DevelopersUiState({
    required this.status,
    this.candidates = const [],
    this.hiredDevelopers = const [],
    this.selectedGrade,
    this.selectedPart,
    this.errorMessage,
    this.noticeMessage,
    this.refreshCostLabel = '100',
    this.canRefreshCandidates = false,
    this.isRefreshing = false,
    this.showPayrollRiskOnly = false,
    this.payrollRiskDeveloperCount = 0,
    this.hireCapacityLabel = '0/0',
    this.isHireCapacityFull = false,
  });

  const DevelopersUiState.initial() : this(status: DevelopersStatus.initial);

  final DevelopersStatus status;
  final List<DeveloperListItemUiModel> candidates;
  final List<DeveloperListItemUiModel> hiredDevelopers;
  final DeveloperGrade? selectedGrade;
  final DeveloperPart? selectedPart;
  final String? errorMessage;
  final String? noticeMessage;
  final String refreshCostLabel;
  final bool canRefreshCandidates;
  final bool isRefreshing;
  final bool showPayrollRiskOnly;
  final int payrollRiskDeveloperCount;
  final String hireCapacityLabel;
  final bool isHireCapacityFull;
}

class DeveloperListItemUiModel {
  const DeveloperListItemUiModel({
    required this.id,
    required this.name,
    required this.gradeLabel,
    required this.parts,
    required this.codePerSecond,
    required this.salary,
    required this.stress,
    required this.codePerSecondLabel,
    required this.salaryLabel,
    required this.stressLabel,
    required this.currentCodePerSecond,
    required this.currentSalary,
    required this.currentStress,
    required this.currentCodePerSecondLabel,
    required this.codeAdjustmentLabels,
    required this.currentSalaryLabel,
    required this.currentPayrollCostPerSecondLabel,
    required this.currentStressLabel,
    required this.welfareComparison,
    required this.hireCostLabel,
    required this.traits,
    required this.canHire,
    required this.canFire,
    required this.isHired,
    required this.payrollPriority,
    required this.payrollPriorityLabel,
    required this.payrollDebtAmount,
    required this.payrollDebtLabel,
    required this.payrollDebtRatioPercent,
    required this.payrollDebtRatioLabel,
    required this.payrollStatusLabel,
    required this.payrollStatusDescription,
    required this.payrollResignationCountdownLabel,
    required this.isPayrollResignationRisk,
    required this.canRepayPayrollDebt,
    this.welfarePenaltyLabel,
    this.disabledReason,
    this.fireDisabledReason,
  });

  final String id;
  final String name;
  final String gradeLabel;
  final List<String> parts;
  final int codePerSecond;
  final int salary;
  final int stress;
  final String codePerSecondLabel;
  final String salaryLabel;
  final String stressLabel;
  final int currentCodePerSecond;
  final int currentSalary;
  final int currentStress;
  final String currentCodePerSecondLabel;
  final List<String> codeAdjustmentLabels;
  final String currentSalaryLabel;
  final String currentPayrollCostPerSecondLabel;
  final String currentStressLabel;
  final WelfareComparisonUiModel welfareComparison;
  final String hireCostLabel;
  final List<DeveloperTraitUiModel> traits;
  final bool canHire;
  final bool canFire;
  final bool isHired;
  final PayrollPriority payrollPriority;
  final String payrollPriorityLabel;
  final int payrollDebtAmount;
  final String payrollDebtLabel;
  final int payrollDebtRatioPercent;
  final String payrollDebtRatioLabel;
  final String payrollStatusLabel;
  final String payrollStatusDescription;
  final String payrollResignationCountdownLabel;
  final bool isPayrollResignationRisk;
  final bool canRepayPayrollDebt;

  /// 재직 중 복지 부족으로 생산량이 줄어든 경우의 표시 문구. 예: `복지 부족 -25%`
  final String? welfarePenaltyLabel;
  final String? disabledReason;
  final String? fireDisabledReason;
}

class WelfareComparisonUiModel {
  const WelfareComparisonUiModel({
    required this.currentWelfareLabel,
    required this.requiredWelfareLabel,
    required this.message,
    required this.progress,
    required this.isEnough,
  });

  final String currentWelfareLabel;
  final String requiredWelfareLabel;
  final String message;
  final double progress;
  final bool isEnough;
}

class DeveloperTraitUiModel {
  const DeveloperTraitUiModel({
    required this.id,
    required this.name,
    required this.description,
    required this.effectLabels,
  });

  final String id;
  final String name;
  final String description;
  final List<String> effectLabels;
}
