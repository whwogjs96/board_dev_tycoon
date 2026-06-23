import '../models/project.dart';
import '../models/project_difficulty.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';

enum StartProjectStatus { started, notFound, requiresDevelopers, alreadyActive }

class StartProjectResult {
  const StartProjectResult(this.status, {this.project});

  final StartProjectStatus status;
  final Project? project;

  bool get isStarted => status == StartProjectStatus.started;
}

class StartProjectUseCase {
  const StartProjectUseCase(
    this._projectRepository,
    this._gameSessionRepository,
  );

  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<StartProjectResult> execute(String projectId) async {
    final project = await _projectRepository.getProjectById(projectId);
    if (project == null) {
      return const StartProjectResult(StartProjectStatus.notFound);
    }

    final state = _gameSessionRepository.currentState;
    if (state.activeProjectId == project.id) {
      return StartProjectResult(
        StartProjectStatus.alreadyActive,
        project: project,
      );
    }
    if (!_canStartWithoutDevelopers(project)) {
      return StartProjectResult(
        StartProjectStatus.requiresDevelopers,
        project: project,
      );
    }

    final progress = Map<String, int>.of(state.projectProgress);
    progress.putIfAbsent(project.id, () => 0);
    _gameSessionRepository.save(
      state.copyWith(activeProjectId: project.id, projectProgress: progress),
    );

    return StartProjectResult(StartProjectStatus.started, project: project);
  }

  bool _canStartWithoutDevelopers(Project project) {
    return project is OutsourceProject &&
        project.difficulty == ProjectDifficulty.beginner;
  }
}
