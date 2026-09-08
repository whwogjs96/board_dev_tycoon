import '../models/developer.dart';
import '../models/developer_part.dart';
import '../models/game_session_state.dart';
import '../models/project.dart';
import '../models/project_difficulty.dart';
import '../repositories/developer_repository.dart';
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
    this._developerRepository,
    this._gameSessionRepository,
  );

  final ProjectRepository _projectRepository;
  final DeveloperRepository _developerRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<StartProjectResult> execute(String projectId) =>
      _gameSessionRepository.transact((session) async {
        final project = await _projectRepository.getProjectById(projectId);
        if (project == null) {
          return const StartProjectResult(StartProjectStatus.notFound);
        }

        final state = session.currentState;
        if (state.activeProjectId == project.id) {
          return StartProjectResult(
            StartProjectStatus.alreadyActive,
            project: project,
          );
        }
        if (!_canStartWithoutDevelopers(project) &&
            !await _hasRequiredDevelopers(project, state)) {
          return StartProjectResult(
            StartProjectStatus.requiresDevelopers,
            project: project,
          );
        }

        final progress = Map<String, int>.of(state.projectProgress);
        progress.putIfAbsent(project.id, () => 0);
        session.save(
          state.copyWith(
            activeProjectId: project.id,
            projectProgress: progress,
          ),
        );

        return StartProjectResult(StartProjectStatus.started, project: project);
      });

  bool _canStartWithoutDevelopers(Project project) {
    return project is OutsourceProject &&
        project.difficulty == ProjectDifficulty.beginner;
  }

  Future<bool> _hasRequiredDevelopers(
    Project project,
    GameSessionState state,
  ) async {
    final hiredDeveloperIds = state.hiredDeveloperIds;
    if (hiredDeveloperIds.isEmpty) {
      return false;
    }
    if (project.requiredParts.isEmpty) {
      return true;
    }

    final availableParts = <DeveloperPart, int>{};
    for (final developerId in hiredDeveloperIds) {
      final developer =
          _findHiredDeveloperSnapshot(state, developerId) ??
          await _developerRepository.getDeveloperById(developerId);
      if (developer == null) {
        continue;
      }
      for (final part in developer.parts) {
        availableParts.update(part, (count) => count + 1, ifAbsent: () => 1);
      }
    }

    for (final requirement in project.requiredParts.entries) {
      if ((availableParts[requirement.key] ?? 0) < requirement.value) {
        return false;
      }
    }
    return true;
  }

  Developer? _findHiredDeveloperSnapshot(
    GameSessionState state,
    String developerId,
  ) => state.hiredDevelopers[developerId];
}
