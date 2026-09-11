import '../models/game_session_state.dart';
import '../models/project.dart';
import '../models/project_grade.dart';
import '../repositories/project_repository.dart';

final class UnlockConditionEvaluator {
  const UnlockConditionEvaluator(this._projectRepository);

  final ProjectRepository _projectRepository;

  Future<UnlockConditionResult> evaluate(
    Iterable<String> conditionIds,
    GameSessionState state,
  ) async {
    final conditions = conditionIds.toList(growable: false);
    if (conditions.isEmpty) {
      return const UnlockConditionResult.unlocked();
    }

    final projects = await _projectRepository.getProjects();
    final unmetLabels = <String>[];
    for (final conditionId in conditions) {
      if (!_isConditionMet(conditionId, state, projects)) {
        unmetLabels.add(labelFor(conditionId));
      }
    }
    return UnlockConditionResult(
      isUnlocked: unmetLabels.isEmpty,
      unmetConditionLabels: List.unmodifiable(unmetLabels),
    );
  }

  String labelFor(String conditionId) {
    return switch (conditionId) {
      'complete_d_projects_3' => 'D등급 프로젝트 3회 완료',
      'unlock_b_grade' => 'B급 개발자 후보 해금',
      'unlock_a_grade' => 'A급 개발자 후보 해금',
      'unlock_s_grade' => 'S급 개발자 후보 해금',
      _ => conditionId,
    };
  }

  bool _isConditionMet(
    String conditionId,
    GameSessionState state,
    List<Project> projects,
  ) {
    return switch (conditionId) {
      'complete_d_projects_3' =>
        _completedProjectCountOfGrade(state, projects, ProjectGrade.d) >= 3,
      'unlock_b_grade' => _isBGradeUnlocked(state, projects),
      'unlock_a_grade' => _isAGradeUnlocked(state, projects),
      'unlock_s_grade' => _isSGradeUnlocked(state, projects),
      _ => false,
    };
  }

  bool _isBGradeUnlocked(GameSessionState state, List<Project> projects) {
    return _hasCompletedProjectOfGrade(state, projects, ProjectGrade.c) ||
        state.welfareScore >= 25;
  }

  bool _isAGradeUnlocked(GameSessionState state, List<Project> projects) {
    return _hasCompletedProjectOfGrade(state, projects, ProjectGrade.b) ||
        state.welfareScore >= 60;
  }

  bool _isSGradeUnlocked(GameSessionState state, List<Project> projects) {
    return _hasCompletedProjectOfGrade(state, projects, ProjectGrade.a) &&
        state.welfareScore >= 100;
  }

  int _completedProjectCountOfGrade(
    GameSessionState state,
    List<Project> projects,
    ProjectGrade grade,
  ) {
    var count = 0;
    for (final project in projects) {
      if (project.grade != grade) {
        continue;
      }
      count += _completedCount(state, project);
    }
    return count;
  }

  bool _hasCompletedProjectOfGrade(
    GameSessionState state,
    List<Project> projects,
    ProjectGrade grade,
  ) {
    return _completedProjectCountOfGrade(state, projects, grade) > 0;
  }

  int _completedCount(GameSessionState state, Project project) {
    return switch (project) {
      OutsourceProject() => state.outsourceCompletionCount(project.id),
      ProductProject() => state.productCompletionCount(project.id),
    };
  }
}

final class UnlockConditionResult {
  const UnlockConditionResult({
    required this.isUnlocked,
    required this.unmetConditionLabels,
  });

  const UnlockConditionResult.unlocked()
    : isUnlocked = true,
      unmetConditionLabels = const [];

  final bool isUnlocked;
  final List<String> unmetConditionLabels;
}
