import '../models/project.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';

enum TerminateOperatingProjectStatus {
  terminated,
  projectNotFound,
  notProductProject,
  notOperating,
}

class TerminateOperatingProjectResult {
  const TerminateOperatingProjectResult(this.status, {this.project});

  final TerminateOperatingProjectStatus status;
  final ProductProject? project;

  bool get isTerminated => status == TerminateOperatingProjectStatus.terminated;
}

class TerminateOperatingProjectUseCase {
  const TerminateOperatingProjectUseCase(
    this._projectRepository,
    this._gameSessionRepository,
  );

  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<TerminateOperatingProjectResult> execute(String projectId) =>
      _gameSessionRepository.transact((session) async {
        final project = await _projectRepository.getProjectById(projectId);
        if (project == null) {
          return const TerminateOperatingProjectResult(
            TerminateOperatingProjectStatus.projectNotFound,
          );
        }
        if (project is! ProductProject) {
          return const TerminateOperatingProjectResult(
            TerminateOperatingProjectStatus.notProductProject,
          );
        }

        final state = session.currentState;
        final currentCount = state.runningProductCount(project.id);
        if (currentCount <= 0) {
          return TerminateOperatingProjectResult(
            TerminateOperatingProjectStatus.notOperating,
            project: project,
          );
        }

        final runningProductCounts = Map<String, int>.of(
          state.runningProductCounts,
        );
        if (currentCount == 1) {
          runningProductCounts.remove(project.id);
        } else {
          runningProductCounts[project.id] = currentCount - 1;
        }

        session.save(
          state.copyWith(runningProductCounts: runningProductCounts),
        );
        return TerminateOperatingProjectResult(
          TerminateOperatingProjectStatus.terminated,
          project: project,
        );
      });
}
