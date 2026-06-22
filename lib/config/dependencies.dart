import '../ui/main_shell/main_shell_view_model.dart';
import '../ui/workspace/workspace_view_model.dart';

class AppDependencies {
  AppDependencies()
    : mainShellViewModel = MainShellViewModel(),
      workspaceViewModel = WorkspaceViewModel();

  final MainShellViewModel mainShellViewModel;
  final WorkspaceViewModel workspaceViewModel;

  void dispose() {
    mainShellViewModel.dispose();
    workspaceViewModel.dispose();
  }
}
