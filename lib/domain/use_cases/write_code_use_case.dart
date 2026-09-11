import '../models/project.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';

enum WriteCodeStatus { applied, completed, noActiveProject, projectNotFound }

class WriteCodeResult {
  const WriteCodeResult({
    required this.status,
    this.project,
    this.appliedCode = 0,
    this.rewardMoney = 0,
  });

  final WriteCodeStatus status;
  final Project? project;
  final int appliedCode;
  final int rewardMoney;

  bool get isCompleted => status == WriteCodeStatus.completed;
}

class WriteCodeUseCase {
  const WriteCodeUseCase(this._projectRepository, this._gameSessionRepository);

  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<WriteCodeResult> execute({int amount = 1}) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', '입력 코드는 0보다 커야 합니다.');
    }
    final targetId = _gameSessionRepository.currentState.activeProjectId;
    if (targetId == null) {
      return const WriteCodeResult(status: WriteCodeStatus.noActiveProject);
    }
    final project = await _projectRepository.getProjectById(targetId);
    if (project == null) {
      return const WriteCodeResult(status: WriteCodeStatus.projectNotFound);
    }
    return _gameSessionRepository.transactSync(
      (session) => _applyProjectTo(session, project, amount),
    );
  }

  Future<WriteCodeResult> applyTo(
    GameSessionTransaction session, {
    int amount = 1,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', '입력 코드는 0보다 커야 합니다.');
    }

    final state = session.currentState;
    final activeProjectId = state.activeProjectId;
    if (activeProjectId == null) {
      return const WriteCodeResult(status: WriteCodeStatus.noActiveProject);
    }

    final project = await _projectRepository.getProjectById(activeProjectId);
    if (project == null) {
      return const WriteCodeResult(status: WriteCodeStatus.projectNotFound);
    }

    return _applyProjectTo(session, project, amount);
  }

  WriteCodeResult _applyProjectTo(
    GameSessionTransaction session,
    Project project,
    int amount,
  ) {
    final latestState = session.currentState;
    if (latestState.activeProjectId != project.id) {
      return const WriteCodeResult(status: WriteCodeStatus.noActiveProject);
    }

    final currentProgress = latestState.progressFor(project.id);
    final remainingCode = project.requiredCode - currentProgress;
    final appliedCode = amount.clamp(0, remainingCode);
    final nextProgress = currentProgress + appliedCode;
    final progress = Map<String, int>.of(latestState.projectProgress)
      ..[project.id] = nextProgress;

    if (nextProgress < project.requiredCode) {
      session.save(latestState.copyWith(projectProgress: progress));
      return WriteCodeResult(
        status: WriteCodeStatus.applied,
        project: project,
        appliedCode: appliedCode,
      );
    }

    var rewardMoney = 0;
    var money = latestState.money;
    final outsourceCompletionCounts = Map<String, int>.of(
      latestState.outsourceCompletionCounts,
    );
    final productCompletionCounts = Map<String, int>.of(
      latestState.productCompletionCounts,
    );
    final runningProductCounts = Map<String, int>.of(
      latestState.runningProductCounts,
    );

    switch (project) {
      case OutsourceProject():
        rewardMoney = project.rewardMoney;
        money += rewardMoney;
        outsourceCompletionCounts.update(
          project.id,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      case ProductProject():
        productCompletionCounts.update(
          project.id,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        runningProductCounts.update(
          project.id,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
    }
    progress.remove(project.id);

    session.save(
      latestState.copyWith(
        money: money,
        activeProjectId: null,
        projectProgress: progress,
        outsourceCompletionCounts: outsourceCompletionCounts,
        productCompletionCounts: productCompletionCounts,
        runningProductCounts: runningProductCounts,
      ),
    );

    return WriteCodeResult(
      status: WriteCodeStatus.completed,
      project: project,
      appliedCode: appliedCode,
      rewardMoney: rewardMoney,
    );
  }
}
