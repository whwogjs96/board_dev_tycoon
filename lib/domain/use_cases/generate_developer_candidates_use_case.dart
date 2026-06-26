import 'dart:math';

import '../models/developer.dart';
import '../models/developer_grade.dart';
import '../models/game_session_state.dart';
import '../models/project.dart';
import '../models/project_difficulty.dart';
import '../models/project_grade.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';

typedef NextRandomInt = int Function(int max);

class GenerateDeveloperCandidatesUseCase {
  GenerateDeveloperCandidatesUseCase(
    this._developerRepository,
    this._projectRepository,
    this._gameSessionRepository, {
    NextRandomInt? nextRandomInt,
    this.candidateCount = 5,
  }) : _nextRandomInt = nextRandomInt ?? Random().nextInt {
    if (candidateCount <= 0) {
      throw ArgumentError.value(
        candidateCount,
        'candidateCount',
        '후보 수는 0보다 커야 합니다.',
      );
    }
  }

  final DeveloperRepository _developerRepository;
  final ProjectRepository _projectRepository;
  final GameSessionRepository _gameSessionRepository;
  final NextRandomInt _nextRandomInt;
  final int candidateCount;

  Future<List<Developer>> execute({bool forceRefresh = false}) async {
    final developers = await _developerRepository.getDevelopers(
      forceRefresh: forceRefresh,
    );
    final projects = await _projectRepository.getProjects(
      forceRefresh: forceRefresh,
    );
    final state = _gameSessionRepository.currentState;
    final weights = DeveloperCandidateGradeWeights.fromState(state, projects);
    final candidates = _selectCandidates(
      developers.where((developer) => !state.isDeveloperHired(developer.id)),
      weights,
    );

    return List.unmodifiable(candidates);
  }

  List<Developer> _selectCandidates(
    Iterable<Developer> developers,
    DeveloperCandidateGradeWeights weights,
  ) {
    final availableByGrade = <DeveloperGrade, List<Developer>>{};
    for (final developer in developers) {
      if (!weights.contains(developer.grade)) {
        continue;
      }
      availableByGrade
          .putIfAbsent(developer.grade, () => <Developer>[])
          .add(developer);
    }

    final selected = <Developer>[];
    final selectedIds = <String>{};
    while (selected.length < candidateCount) {
      final availableGrades = weights.entries
          .where((entry) {
            final developers = availableByGrade[entry.grade] ?? const [];
            return developers.any(
              (developer) => !selectedIds.contains(developer.id),
            );
          })
          .toList(growable: false);
      if (availableGrades.isEmpty) {
        break;
      }

      final grade = _rollGrade(availableGrades);
      final pool = availableByGrade[grade]!
          .where((developer) => !selectedIds.contains(developer.id))
          .toList(growable: false);
      final developer = pool[_nextRandomInt(pool.length)];
      selected.add(developer);
      selectedIds.add(developer.id);
    }

    return selected;
  }

  DeveloperGrade _rollGrade(List<DeveloperGradeWeight> weights) {
    final totalWeight = weights.fold<int>(
      0,
      (sum, entry) => sum + entry.weight,
    );
    var roll = _nextRandomInt(totalWeight);
    for (final entry in weights) {
      if (roll < entry.weight) {
        return entry.grade;
      }
      roll -= entry.weight;
    }
    return weights.last.grade;
  }
}

class DeveloperCandidateGradeWeights {
  const DeveloperCandidateGradeWeights(this.entries);

  factory DeveloperCandidateGradeWeights.fromState(
    GameSessionState state,
    List<Project> projects,
  ) {
    final highestGrade = _highestUnlockedGrade(state, projects);
    return switch (highestGrade) {
      DeveloperGrade.s => const DeveloperCandidateGradeWeights([
        DeveloperGradeWeight(DeveloperGrade.d, 40),
        DeveloperGradeWeight(DeveloperGrade.c, 30),
        DeveloperGradeWeight(DeveloperGrade.b, 18),
        DeveloperGradeWeight(DeveloperGrade.a, 10),
        DeveloperGradeWeight(DeveloperGrade.s, 2),
      ]),
      DeveloperGrade.a => const DeveloperCandidateGradeWeights([
        DeveloperGradeWeight(DeveloperGrade.d, 50),
        DeveloperGradeWeight(DeveloperGrade.c, 30),
        DeveloperGradeWeight(DeveloperGrade.b, 15),
        DeveloperGradeWeight(DeveloperGrade.a, 5),
      ]),
      DeveloperGrade.b => const DeveloperCandidateGradeWeights([
        DeveloperGradeWeight(DeveloperGrade.d, 55),
        DeveloperGradeWeight(DeveloperGrade.c, 35),
        DeveloperGradeWeight(DeveloperGrade.b, 10),
      ]),
      DeveloperGrade.c => const DeveloperCandidateGradeWeights([
        DeveloperGradeWeight(DeveloperGrade.d, 80),
        DeveloperGradeWeight(DeveloperGrade.c, 20),
      ]),
      DeveloperGrade.d => const DeveloperCandidateGradeWeights([
        DeveloperGradeWeight(DeveloperGrade.d, 100),
      ]),
    };
  }

  final List<DeveloperGradeWeight> entries;

  bool contains(DeveloperGrade grade) {
    return entries.any((entry) => entry.grade == grade);
  }

  static DeveloperGrade _highestUnlockedGrade(
    GameSessionState state,
    List<Project> projects,
  ) {
    if (_hasCompletedProjectOfGrade(state, projects, ProjectGrade.a) &&
        state.welfareScore >= 100) {
      return DeveloperGrade.s;
    }
    if (_hasCompletedProjectOfGrade(state, projects, ProjectGrade.b) ||
        state.welfareScore >= 60) {
      return DeveloperGrade.a;
    }
    if (_hasCompletedProjectOfGrade(state, projects, ProjectGrade.c) ||
        state.welfareScore >= 25) {
      return DeveloperGrade.b;
    }
    if (_beginnerOutsourceCompletionCount(state, projects) >= 2) {
      return DeveloperGrade.c;
    }
    return DeveloperGrade.d;
  }

  static int _beginnerOutsourceCompletionCount(
    GameSessionState state,
    List<Project> projects,
  ) {
    var count = 0;
    for (final project in projects.whereType<OutsourceProject>()) {
      if (project.difficulty == ProjectDifficulty.beginner) {
        count += state.outsourceCompletionCount(project.id);
      }
    }
    return count;
  }

  static bool _hasCompletedProjectOfGrade(
    GameSessionState state,
    List<Project> projects,
    ProjectGrade grade,
  ) {
    for (final project in projects) {
      final completedCount = switch (project) {
        OutsourceProject() => state.outsourceCompletionCount(project.id),
        ProductProject() => state.runningProductCount(project.id),
      };
      if (project.grade == grade && completedCount > 0) {
        return true;
      }
    }
    return false;
  }
}

class DeveloperGradeWeight {
  const DeveloperGradeWeight(this.grade, this.weight)
    : assert(weight > 0, '가중치는 0보다 커야 합니다.');

  final DeveloperGrade grade;
  final int weight;
}
