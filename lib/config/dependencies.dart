import '../data/repositories/active_event_repository.dart';
import '../data/repositories/developer_repository.dart';
import '../data/repositories/developer_trait_repository.dart';
import '../data/repositories/equipment_repository.dart';
import '../data/repositories/in_memory_game_session_repository.dart';
import '../data/repositories/persistent_game_session_repository.dart';
import '../data/repositories/project_repository.dart';
import '../data/repositories/welfare_repository.dart';
import '../data/services/background_json_codec.dart';
import '../data/services/json_asset_service.dart';
import '../data/services/local_save_service.dart';
import '../data/services/string_key_value_store.dart';
import '../domain/repositories/active_event_repository.dart';
import '../domain/repositories/developer_repository.dart';
import '../domain/repositories/developer_trait_repository.dart';
import '../domain/repositories/equipment_repository.dart';
import '../domain/repositories/game_session_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../domain/repositories/welfare_repository.dart';
import '../domain/services/active_event_effect_calculator.dart';
import '../domain/services/active_event_spawn_service.dart';
import '../domain/services/auto_code_production_service.dart';
import '../domain/services/developer_trait_effect_calculator.dart';
import '../domain/services/economy_expense_settlement_service.dart';
import '../domain/services/game_log_service.dart';
import '../domain/services/game_tick_service.dart';
import '../domain/services/offline_settlement_service.dart';
import '../domain/services/payroll_expense_service.dart';
import '../domain/services/production_flow_calculator.dart';
import '../domain/services/unlock_condition_evaluator.dart';
import '../domain/services/welfare_effect_calculator.dart';
import '../domain/services/welfare_expense_service.dart';
import '../domain/use_cases/active_event_use_cases.dart';
import '../domain/use_cases/developer_employment_use_cases.dart';
import '../domain/use_cases/equipment_use_cases.dart';
import '../domain/use_cases/generate_developer_candidates_use_case.dart';
import '../domain/use_cases/incentive_use_case.dart';
import '../domain/use_cases/repay_payroll_debt_use_case.dart';
import '../domain/use_cases/start_project_use_case.dart';
import '../domain/use_cases/terminate_operating_project_use_case.dart';
import '../domain/use_cases/welfare_activation_use_case.dart';
import '../domain/use_cases/welfare_purchase_use_case.dart';
import '../domain/use_cases/welfare_shutdown_priority_use_case.dart';
import '../domain/use_cases/write_code_use_case.dart';
import '../ui/app/game_runtime_lifecycle_controller.dart';
import '../ui/company/company_view_model.dart';
import '../ui/developers/developers_view_model.dart';
import '../ui/main_shell/main_shell_view_model.dart';
import '../ui/projects/projects_view_model.dart';
import '../ui/settings/settings_view_model.dart';
import '../ui/workspace/workspace_view_model.dart';

class AppDependencies {
  AppDependencies._({
    required this.jsonAssetService,
    required this.developerRepository,
    required this.developerTraitRepository,
    required this.projectRepository,
    required this.activeEventRepository,
    required this.welfareRepository,
    required this.equipmentRepository,
    required this.gameSessionRepository,
  }) {
    startProjectUseCase = StartProjectUseCase(
      projectRepository,
      developerRepository,
      gameSessionRepository,
    );
    writeCodeUseCase = WriteCodeUseCase(
      projectRepository,
      gameSessionRepository,
    );
    activeEventEffectCalculator = RuntimeActiveEventEffectCalculator(
      gameSessionRepository,
      activeEventRepository,
    );
    acceptActiveEventUseCase = AcceptActiveEventUseCase(
      gameSessionRepository,
      activeEventRepository,
    );
    dismissActiveEventUseCase = DismissActiveEventUseCase(
      gameSessionRepository,
    );
    recordActivePlayUseCase = RecordActivePlayUseCase(gameSessionRepository);
    activeEventSpawnService = ActiveEventSpawnService(
      gameSessionRepository,
      activeEventRepository,
    );
    welfareEffectCalculator = ActiveWelfareEffectCalculator(
      gameSessionRepository,
      welfareRepository,
      equipmentRepository,
    );
    unlockConditionEvaluator = UnlockConditionEvaluator(projectRepository);
    developerTraitEffectCalculator = ActiveDeveloperTraitEffectCalculator(
      developerTraitRepository,
    );
    productionFlowCalculator = ProductionFlowCalculator(
      developerRepository,
      projectRepository,
      welfareRepository,
      equipmentRepository,
      activeEventRepository,
      developerTraitEffectCalculator,
    );
    terminateOperatingProjectUseCase = TerminateOperatingProjectUseCase(
      projectRepository,
      gameSessionRepository,
    );
    autoCodeProductionService = AutoCodeProductionService(
      gameSessionRepository,
      writeCodeUseCase,
      productionFlowCalculator: productionFlowCalculator,
    );
    payrollExpenseService = PayrollExpenseService(
      gameSessionRepository,
      developerRepository,
      welfareEffectCalculator: welfareEffectCalculator,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
    );
    welfareExpenseService = WelfareExpenseService(
      gameSessionRepository,
      welfareRepository,
    );
    economyExpenseSettlementService = EconomyExpenseSettlementService(
      payrollExpenseService,
      welfareExpenseService,
    );
    gameTickService = GameTickService(
      autoCodeProductionService,
      economyExpenseSettlementService,
    );
    offlineSettlementService = OfflineSettlementService(gameTickService);
    hireDeveloperUseCase = HireDeveloperUseCase(
      developerRepository,
      gameSessionRepository,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
      welfareEffectCalculator: welfareEffectCalculator,
    );
    fireDeveloperUseCase = FireDeveloperUseCase(
      gameSessionRepository,
      developerRepository,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
    );
    refreshDeveloperCandidatesUseCase = RefreshDeveloperCandidatesUseCase(
      gameSessionRepository,
    );
    grantIncentiveUseCase = GrantIncentiveUseCase(gameSessionRepository);
    repayPayrollDebtUseCase = RepayPayrollDebtUseCase(
      gameSessionRepository,
      developerRepository,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
    );
    purchaseWelfareUseCase = PurchaseWelfareUseCase(
      welfareRepository,
      gameSessionRepository,
      unlockConditionEvaluator,
    );
    activateWelfareUseCase = ActivateWelfareUseCase(
      welfareRepository,
      gameSessionRepository,
    );
    deactivateWelfareUseCase = DeactivateWelfareUseCase(
      welfareRepository,
      gameSessionRepository,
    );
    setWelfareShutdownPriorityUseCase = SetWelfareShutdownPriorityUseCase(
      gameSessionRepository,
    );
    purchaseEquipmentUseCase = PurchaseEquipmentUseCase(
      equipmentRepository,
      gameSessionRepository,
      unlockConditionEvaluator,
    );
    activateEquipmentUseCase = ActivateEquipmentUseCase(
      equipmentRepository,
      gameSessionRepository,
    );
    deactivateEquipmentUseCase = DeactivateEquipmentUseCase(
      equipmentRepository,
      gameSessionRepository,
    );
    upgradeEquipmentUseCase = UpgradeEquipmentUseCase(
      equipmentRepository,
      gameSessionRepository,
    );
    generateDeveloperCandidatesUseCase = GenerateDeveloperCandidatesUseCase(
      developerRepository,
      projectRepository,
      gameSessionRepository,
      welfareEffectCalculator: welfareEffectCalculator,
    );
    gameLogService = GameLogService(gameSessionRepository);
    mainShellViewModel = MainShellViewModel(
      gameSessionRepository,
      developerRepository,
      projectRepository,
      welfareRepository,
      welfareEffectCalculator,
      developerTraitEffectCalculator,
      gameLogService,
      productionFlowCalculator: productionFlowCalculator,
    );
    gameRuntimeLifecycleController = GameRuntimeLifecycleController(
      gameSessionRepository: gameSessionRepository,
      offlineSettlementRunner: offlineSettlementService,
      runtimeServices: [gameTickService, activeEventSpawnService],
      onOfflineSettlement: mainShellViewModel.showOfflineSettlement,
    );
    developersViewModel = DevelopersViewModel(
      generateDeveloperCandidatesUseCase,
      hireDeveloperUseCase,
      fireDeveloperUseCase,
      refreshDeveloperCandidatesUseCase,
      repayPayrollDebtUseCase,
      gameSessionRepository,
      developerTraitRepository: developerTraitRepository,
      developerRepository: developerRepository,
      gameLogService: gameLogService,
      welfareEffectCalculator: welfareEffectCalculator,
    );
    projectsViewModel = ProjectsViewModel(
      projectRepository,
      gameSessionRepository,
      startProjectUseCase,
      terminateOperatingProjectUseCase,
      developerRepository: developerRepository,
      welfareEffectCalculator: welfareEffectCalculator,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
      gameLogService: gameLogService,
      productionFlowCalculator: productionFlowCalculator,
    );
    workspaceViewModel = WorkspaceViewModel(
      projectRepository,
      developerRepository,
      welfareRepository,
      gameSessionRepository,
      writeCodeUseCase,
      activeEventRepository: activeEventRepository,
      acceptActiveEventUseCase: acceptActiveEventUseCase,
      dismissActiveEventUseCase: dismissActiveEventUseCase,
      recordActivePlayUseCase: recordActivePlayUseCase,
      activeEventEffectCalculator: activeEventEffectCalculator,
      welfareEffectCalculator: welfareEffectCalculator,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
      gameLogService: gameLogService,
      productionFlowCalculator: productionFlowCalculator,
    );
    companyViewModel = CompanyViewModel(
      welfareRepository,
      equipmentRepository,
      developerRepository,
      projectRepository,
      unlockConditionEvaluator,
      gameSessionRepository,
      purchaseWelfareUseCase,
      activateWelfareUseCase,
      deactivateWelfareUseCase,
      setWelfareShutdownPriorityUseCase,
      purchaseEquipmentUseCase,
      activateEquipmentUseCase,
      deactivateEquipmentUseCase,
      upgradeEquipmentUseCase,
      grantIncentiveUseCase,
      developerTraitEffectCalculator: developerTraitEffectCalculator,
      gameLogService: gameLogService,
      productionFlowCalculator: productionFlowCalculator,
    );
    settingsViewModel = SettingsViewModel(gameSessionRepository);
  }

  static AppDependencies create() {
    final jsonAssetService = JsonAssetService();
    final developerRepository = AssetDeveloperRepository(jsonAssetService);
    final developerTraitRepository = AssetDeveloperTraitRepository(
      jsonAssetService,
    );
    final projectRepository = AssetProjectRepository(jsonAssetService);
    final activeEventRepository = AssetActiveEventRepository(jsonAssetService);
    final welfareRepository = AssetWelfareRepository(jsonAssetService);
    final equipmentRepository = AssetEquipmentRepository(jsonAssetService);
    final keyValueStore = SharedPreferencesAsyncStore();
    final localSaveService = LocalSaveService(keyValueStore);
    final gameSessionRepository = PersistentGameSessionRepository(
      localSaveService,
    );
    return AppDependencies._(
      jsonAssetService: jsonAssetService,
      developerRepository: developerRepository,
      developerTraitRepository: developerTraitRepository,
      projectRepository: projectRepository,
      activeEventRepository: activeEventRepository,
      welfareRepository: welfareRepository,
      equipmentRepository: equipmentRepository,
      gameSessionRepository: gameSessionRepository,
    );
  }

  Future<OfflineSettlementResult> restoreGameSession({
    void Function()? onSettling,
  }) async {
    final repository = gameSessionRepository;
    if (repository is PersistentGameSessionRepository) {
      try {
        await repository.initialize(deferPersistence: true);
        onSettling?.call();
        final result = await offlineSettlementService
            .settleFrom(repository.lastRestoredSavedAt)
            .timeout(const Duration(seconds: 15));
        await repository.completeStartupRestore();
        return result;
      } on Object {
        repository.dispose();
        rethrow;
      }
    }
    return const OfflineSettlementResult.skipped();
  }

  Future<void>? _startup;

  Future<void> restoreGameSessionAndStartRuntime({
    void Function()? onSettling,
  }) => _startup ??= _restoreAndStart(onSettling);

  Future<void> _restoreAndStart(void Function()? onSettling) async {
    final result = await restoreGameSession(onSettling: onSettling);
    if (_runtimeServicesDisposed) return;
    mainShellViewModel.showOfflineSettlement(result);
    startRuntimeServices();
  }

  void startRuntimeServices() {
    gameRuntimeLifecycleController.startRuntime();
  }

  factory AppDependencies.inMemory({GameSessionRepository? sessionRepository}) {
    final jsonAssetService = JsonAssetService(
      jsonCodec: const BackgroundJsonCodec(useBackground: false),
    );
    return AppDependencies._(
      jsonAssetService: jsonAssetService,
      developerRepository: AssetDeveloperRepository(jsonAssetService),
      developerTraitRepository: AssetDeveloperTraitRepository(jsonAssetService),
      projectRepository: AssetProjectRepository(jsonAssetService),
      activeEventRepository: AssetActiveEventRepository(jsonAssetService),
      welfareRepository: AssetWelfareRepository(jsonAssetService),
      equipmentRepository: AssetEquipmentRepository(jsonAssetService),
      gameSessionRepository:
          sessionRepository ?? InMemoryGameSessionRepository(),
    );
  }

  final JsonAssetService jsonAssetService;
  final DeveloperRepository developerRepository;
  final DeveloperTraitRepository developerTraitRepository;
  final ProjectRepository projectRepository;
  final ActiveEventRepository activeEventRepository;
  final WelfareRepository welfareRepository;
  final EquipmentRepository equipmentRepository;
  final GameSessionRepository gameSessionRepository;
  late final StartProjectUseCase startProjectUseCase;
  late final WriteCodeUseCase writeCodeUseCase;
  late final RuntimeActiveEventEffectCalculator activeEventEffectCalculator;
  late final AcceptActiveEventUseCase acceptActiveEventUseCase;
  late final DismissActiveEventUseCase dismissActiveEventUseCase;
  late final RecordActivePlayUseCase recordActivePlayUseCase;
  late final ActiveEventSpawnService activeEventSpawnService;
  late final TerminateOperatingProjectUseCase terminateOperatingProjectUseCase;
  late final ActiveWelfareEffectCalculator welfareEffectCalculator;
  late final ActiveDeveloperTraitEffectCalculator
  developerTraitEffectCalculator;
  late final ProductionFlowCalculator productionFlowCalculator;
  late final UnlockConditionEvaluator unlockConditionEvaluator;
  late final AutoCodeProductionService autoCodeProductionService;
  late final PayrollExpenseService payrollExpenseService;
  late final WelfareExpenseService welfareExpenseService;
  late final EconomyExpenseSettlementService economyExpenseSettlementService;
  late final GameTickService gameTickService;
  late final OfflineSettlementService offlineSettlementService;
  late final HireDeveloperUseCase hireDeveloperUseCase;
  late final FireDeveloperUseCase fireDeveloperUseCase;
  late final RefreshDeveloperCandidatesUseCase
  refreshDeveloperCandidatesUseCase;
  late final GrantIncentiveUseCase grantIncentiveUseCase;
  late final RepayPayrollDebtUseCase repayPayrollDebtUseCase;
  late final PurchaseWelfareUseCase purchaseWelfareUseCase;
  late final ActivateWelfareUseCase activateWelfareUseCase;
  late final DeactivateWelfareUseCase deactivateWelfareUseCase;
  late final SetWelfareShutdownPriorityUseCase
  setWelfareShutdownPriorityUseCase;
  late final PurchaseEquipmentUseCase purchaseEquipmentUseCase;
  late final ActivateEquipmentUseCase activateEquipmentUseCase;
  late final DeactivateEquipmentUseCase deactivateEquipmentUseCase;
  late final UpgradeEquipmentUseCase upgradeEquipmentUseCase;
  late final GenerateDeveloperCandidatesUseCase
  generateDeveloperCandidatesUseCase;
  late final GameLogService gameLogService;
  late final MainShellViewModel mainShellViewModel;
  late final GameRuntimeLifecycleController gameRuntimeLifecycleController;
  late final DevelopersViewModel developersViewModel;
  late final ProjectsViewModel projectsViewModel;
  late final WorkspaceViewModel workspaceViewModel;
  late final CompanyViewModel companyViewModel;
  late final SettingsViewModel settingsViewModel;
  bool _runtimeServicesDisposed = false;
  bool _viewModelsDisposed = false;
  bool _repositoryDisposed = false;

  void stopRuntimeServices() {
    if (_runtimeServicesDisposed) {
      return;
    }
    _runtimeServicesDisposed = true;
    gameRuntimeLifecycleController.dispose();
    gameTickService.dispose();
    autoCodeProductionService.dispose();
    economyExpenseSettlementService.dispose();
    activeEventSpawnService.dispose();
    payrollExpenseService.dispose();
    welfareExpenseService.dispose();
  }

  Future<void> shutdown() async {
    stopRuntimeServices();
    _disposeViewModels();
    try {
      await gameRuntimeLifecycleController.waitForIdle();
      await gameSessionRepository.flush();
    } finally {
      _disposeRepository();
    }
  }

  void dispose() {
    stopRuntimeServices();
    _disposeViewModels();
    _disposeRepository();
  }

  void _disposeViewModels() {
    if (_viewModelsDisposed) {
      return;
    }
    _viewModelsDisposed = true;
    mainShellViewModel.dispose();
    developersViewModel.dispose();
    projectsViewModel.dispose();
    workspaceViewModel.dispose();
    companyViewModel.dispose();
    settingsViewModel.dispose();
  }

  void _disposeRepository() {
    if (_repositoryDisposed) {
      return;
    }
    _repositoryDisposed = true;
    gameSessionRepository.dispose();
  }
}
