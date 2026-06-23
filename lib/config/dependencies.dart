import '../data/repositories/in_memory_game_session_repository.dart';
import '../data/repositories/project_repository.dart';
import '../data/services/json_asset_service.dart';
import '../data/services/local_save_service.dart';
import '../data/services/string_key_value_store.dart';
import '../domain/repositories/game_session_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../domain/use_cases/start_project_use_case.dart';
import '../domain/use_cases/write_code_use_case.dart';
import '../ui/main_shell/main_shell_view_model.dart';
import '../ui/projects/projects_view_model.dart';
import '../ui/workspace/workspace_view_model.dart';

class AppDependencies {
  AppDependencies() {
    jsonAssetService = JsonAssetService();
    keyValueStore = SharedPreferencesAsyncStore();
    localSaveService = LocalSaveService(keyValueStore);
    projectRepository = AssetProjectRepository(jsonAssetService);
    gameSessionRepository = InMemoryGameSessionRepository();
    startProjectUseCase = StartProjectUseCase(
      projectRepository,
      gameSessionRepository,
    );
    writeCodeUseCase = WriteCodeUseCase(
      projectRepository,
      gameSessionRepository,
    );
    mainShellViewModel = MainShellViewModel(gameSessionRepository);
    projectsViewModel = ProjectsViewModel(
      projectRepository,
      gameSessionRepository,
      startProjectUseCase,
    );
    workspaceViewModel = WorkspaceViewModel(
      projectRepository,
      gameSessionRepository,
      writeCodeUseCase,
    );
  }

  late final JsonAssetService jsonAssetService;
  late final StringKeyValueStore keyValueStore;
  late final LocalSaveService localSaveService;
  late final ProjectRepository projectRepository;
  late final GameSessionRepository gameSessionRepository;
  late final StartProjectUseCase startProjectUseCase;
  late final WriteCodeUseCase writeCodeUseCase;
  late final MainShellViewModel mainShellViewModel;
  late final ProjectsViewModel projectsViewModel;
  late final WorkspaceViewModel workspaceViewModel;

  void dispose() {
    mainShellViewModel.dispose();
    projectsViewModel.dispose();
    workspaceViewModel.dispose();
    gameSessionRepository.dispose();
  }
}
