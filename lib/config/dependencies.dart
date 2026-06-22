import '../data/repositories/project_repository.dart';
import '../data/services/json_asset_service.dart';
import '../ui/main_shell/main_shell_view_model.dart';
import '../ui/workspace/workspace_view_model.dart';

class AppDependencies {
  AppDependencies() {
    jsonAssetService = JsonAssetService();
    projectRepository = AssetProjectRepository(jsonAssetService);
    mainShellViewModel = MainShellViewModel();
    workspaceViewModel = WorkspaceViewModel();
  }

  late final JsonAssetService jsonAssetService;
  late final ProjectRepository projectRepository;
  late final MainShellViewModel mainShellViewModel;
  late final WorkspaceViewModel workspaceViewModel;

  void dispose() {
    mainShellViewModel.dispose();
    workspaceViewModel.dispose();
  }
}
