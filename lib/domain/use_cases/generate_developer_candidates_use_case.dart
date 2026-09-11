import 'dart:math';
import 'dart:isolate';

import '../models/developer.dart';
import '../models/developer_grade.dart';
import '../models/game_session_state.dart';
import '../models/project.dart';
import '../models/project_difficulty.dart';
import '../models/project_grade.dart';
import '../models/welfare_effect.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../repositories/project_repository.dart';
import '../services/welfare_effect_calculator.dart';

typedef NextRandomInt = int Function(int max);

class CandidateRefreshFundsException implements Exception {
  const CandidateRefreshFundsException(this.cost);
  final int cost;
}

class GenerateDeveloperCandidatesUseCase {
  GenerateDeveloperCandidatesUseCase(
    this._developerRepository,
    this._projectRepository,
    this._gameSessionRepository, {
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    NextRandomInt? nextRandomInt,
    this.candidateCount = 5,
  }) : _welfareEffectCalculator = welfareEffectCalculator,
       _nextRandomInt = nextRandomInt ?? Random().nextInt,
       _usesInjectedRandom = nextRandomInt != null {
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
  final WelfareEffectCalculator _welfareEffectCalculator;
  final NextRandomInt _nextRandomInt;
  final bool _usesInjectedRandom;
  final Random _seedRandom = Random();
  final int candidateCount;

  Future<List<Developer>> execute({
    bool forceRefresh = false,
    int refreshCost = 0,
  }) => _gameSessionRepository.transact((session) async {
    if (refreshCost < 0 || (!forceRefresh && refreshCost != 0)) {
      throw ArgumentError.value(refreshCost, 'refreshCost');
    }
    final state = session.currentState;
    if (state.money < refreshCost) {
      throw CandidateRefreshFundsException(refreshCost);
    }
    if (!forceRefresh && state.developerCandidates.isNotEmpty) {
      return List.unmodifiable(state.developerCandidates);
    }

    final developers = await _developerRepository.getDevelopers(
      forceRefresh: forceRefresh,
    );
    final projects = await _projectRepository.getProjects(
      forceRefresh: forceRefresh,
    );
    final highGradeChanceBonusPercent = await _welfareEffectCalculator
        .percentFor(WelfareEffectType.candidateHighGradeChancePercent, state);
    final weights = DeveloperCandidateGradeWeights.fromState(
      state,
      projects,
      highGradeChanceBonusPercent: highGradeChanceBonusPercent,
    );
    final generation = state.developerCandidateGeneration;
    final candidates = await _generateCandidates(
      developers,
      weights,
      generation: generation,
    );

    session.save(
      state.copyWith(
        money: state.money - refreshCost,
        developerCandidates: candidates,
        developerCandidateGeneration: generation + 1,
      ),
    );
    return List.unmodifiable(candidates);
  });

  Future<List<Developer>> _generateCandidates(
    List<Developer> developers,
    DeveloperCandidateGradeWeights weights, {
    required int generation,
  }) {
    if (_usesInjectedRandom) {
      return Future.value(
        _generateDeveloperCandidates(
          developers: developers,
          weights: weights,
          candidateCount: candidateCount,
          generation: generation,
          nextRandomInt: _nextRandomInt,
        ),
      );
    }

    final input = _DeveloperCandidateGenerationInput(
      developers: developers,
      weights: weights,
      candidateCount: candidateCount,
      generation: generation,
      seed: _seedRandom.nextInt(0x7fffffff),
    );
    return Isolate.run(() => _generateDeveloperCandidatesInBackground(input));
  }
}

List<Developer> _generateDeveloperCandidatesInBackground(
  _DeveloperCandidateGenerationInput input,
) {
  final random = Random(input.seed);
  return _generateDeveloperCandidates(
    developers: input.developers,
    weights: input.weights,
    candidateCount: input.candidateCount,
    generation: input.generation,
    nextRandomInt: random.nextInt,
  );
}

List<Developer> _generateDeveloperCandidates({
  required List<Developer> developers,
  required DeveloperCandidateGradeWeights weights,
  required int candidateCount,
  required int generation,
  required NextRandomInt nextRandomInt,
}) {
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
  final namePool = developers.map((developer) => developer.name).toList();
  while (selected.length < candidateCount) {
    final availableGrades = weights.entries
        .where((entry) {
          final developers = availableByGrade[entry.grade] ?? const [];
          return developers.isNotEmpty;
        })
        .toList(growable: false);
    if (availableGrades.isEmpty) {
      break;
    }

    final grade = _rollGrade(availableGrades, nextRandomInt);
    final templatePool = availableByGrade[grade]!;
    final template = templatePool[nextRandomInt(templatePool.length)];
    final name = namePool[nextRandomInt(namePool.length)];
    selected.add(
      _rollCandidate(
        template: template,
        name: name,
        generation: generation,
        index: selected.length,
        nextRandomInt: nextRandomInt,
      ),
    );
  }

  return selected;
}

DeveloperGrade _rollGrade(
  List<DeveloperGradeWeight> weights,
  NextRandomInt nextRandomInt,
) {
  final totalWeight = weights.fold<int>(0, (sum, entry) => sum + entry.weight);
  var roll = nextRandomInt(totalWeight);
  for (final entry in weights) {
    if (roll < entry.weight) {
      return entry.grade;
    }
    roll -= entry.weight;
  }
  return weights.last.grade;
}

Developer _rollCandidate({
  required Developer template,
  required String name,
  required int generation,
  required int index,
  required NextRandomInt nextRandomInt,
}) {
  final ranges = DeveloperCandidateStatRanges.forGrade(template.grade);
  final codePerSecond = _rollWeightedInt(
    ranges.codePerSecondMin,
    ranges.codePerSecondMax,
    better: _BetterStatValue.higher,
    nextRandomInt: nextRandomInt,
  );
  final salary = _rollWeightedInt(
    ranges.salaryMin,
    ranges.salaryMax,
    better: _BetterStatValue.lower,
    nextRandomInt: nextRandomInt,
  );
  final stress = _rollWeightedInt(
    ranges.stressMin,
    ranges.stressMax,
    better: _BetterStatValue.lower,
    nextRandomInt: nextRandomInt,
  );
  final hireCost = _rollWeightedInt(
    ranges.hireCostMin,
    ranges.hireCostMax,
    better: _BetterStatValue.lower,
    nextRandomInt: nextRandomInt,
  );

  return Developer(
    id: 'candidate_${generation}_${index}_${template.id}',
    name: name,
    grade: template.grade,
    parts: template.parts,
    codePerSecond: codePerSecond,
    salary: salary,
    stress: stress,
    hireCost: hireCost,
    traitIds: _rollTraitIds(template.traitIds, nextRandomInt),
  );
}

int _rollWeightedInt(
  int min,
  int max, {
  required _BetterStatValue better,
  required NextRandomInt nextRandomInt,
}) {
  if (min > max) {
    throw ArgumentError.value('$min..$max', 'range', '최솟값은 최댓값보다 클 수 없습니다.');
  }

  final weights = <int>[];
  for (var value = min; value <= max; value += 1) {
    final distanceFromBest = switch (better) {
      _BetterStatValue.higher => max - value,
      _BetterStatValue.lower => value - min,
    };
    weights.add(distanceFromBest + 1);
  }

  final totalWeight = weights.fold<int>(0, (sum, weight) => sum + weight);
  var roll = nextRandomInt(totalWeight);
  for (var index = 0; index < weights.length; index += 1) {
    final weight = weights[index];
    if (roll < weight) {
      return min + index;
    }
    roll -= weight;
  }
  return max;
}

List<String> _rollTraitIds(
  List<String> templateTraitIds,
  NextRandomInt nextRandomInt,
) {
  if (templateTraitIds.isEmpty || nextRandomInt(100) >= 35) {
    return const [];
  }
  return [templateTraitIds[nextRandomInt(templateTraitIds.length)]];
}

enum _BetterStatValue { higher, lower }

final class _DeveloperCandidateGenerationInput {
  const _DeveloperCandidateGenerationInput({
    required this.developers,
    required this.weights,
    required this.candidateCount,
    required this.generation,
    required this.seed,
  });

  final List<Developer> developers;
  final DeveloperCandidateGradeWeights weights;
  final int candidateCount;
  final int generation;
  final int seed;
}

class DeveloperCandidateStatRanges {
  const DeveloperCandidateStatRanges({
    required this.codePerSecondMin,
    required this.codePerSecondMax,
    required this.salaryMin,
    required this.salaryMax,
    required this.stressMin,
    required this.stressMax,
    required this.hireCostMin,
    required this.hireCostMax,
  });

  final int codePerSecondMin;
  final int codePerSecondMax;
  final int salaryMin;
  final int salaryMax;
  final int stressMin;
  final int stressMax;
  final int hireCostMin;
  final int hireCostMax;

  static DeveloperCandidateStatRanges forGrade(DeveloperGrade grade) {
    return switch (grade) {
      DeveloperGrade.s => const DeveloperCandidateStatRanges(
        codePerSecondMin: 220,
        codePerSecondMax: 350,
        salaryMin: 15000,
        salaryMax: 25000,
        stressMin: 110,
        stressMax: 160,
        hireCostMin: 75000,
        hireCostMax: 140000,
      ),
      DeveloperGrade.a => const DeveloperCandidateStatRanges(
        codePerSecondMin: 90,
        codePerSecondMax: 160,
        salaryMin: 4500,
        salaryMax: 8000,
        stressMin: 70,
        stressMax: 100,
        hireCostMin: 18000,
        hireCostMax: 36000,
      ),
      DeveloperGrade.b => const DeveloperCandidateStatRanges(
        codePerSecondMin: 35,
        codePerSecondMax: 70,
        salaryMin: 1000,
        salaryMax: 2000,
        stressMin: 35,
        stressMax: 60,
        hireCostMin: 3000,
        hireCostMax: 8000,
      ),
      DeveloperGrade.c => const DeveloperCandidateStatRanges(
        codePerSecondMin: 12,
        codePerSecondMax: 25,
        salaryMin: 300,
        salaryMax: 600,
        stressMin: 15,
        stressMax: 25,
        hireCostMin: 900,
        hireCostMax: 2200,
      ),
      DeveloperGrade.d => const DeveloperCandidateStatRanges(
        codePerSecondMin: 3,
        codePerSecondMax: 10,
        salaryMin: 90,
        salaryMax: 200,
        stressMin: 0,
        stressMax: 0,
        hireCostMin: 250,
        hireCostMax: 700,
      ),
    };
  }
}

class DeveloperCandidateGradeWeights {
  const DeveloperCandidateGradeWeights(this.entries);

  factory DeveloperCandidateGradeWeights.fromState(
    GameSessionState state,
    List<Project> projects, {
    int highGradeChanceBonusPercent = 0,
  }) {
    final highestGrade = _highestUnlockedGrade(state, projects);
    final weights = switch (highestGrade) {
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
    return weights.boostHighGradeChance(highGradeChanceBonusPercent);
  }

  final List<DeveloperGradeWeight> entries;

  bool contains(DeveloperGrade grade) {
    return entries.any((entry) => entry.grade == grade);
  }

  DeveloperCandidateGradeWeights boostHighGradeChance(int bonusPercent) {
    if (bonusPercent <= 0 || entries.length < 2) {
      return this;
    }

    final boostedEntries = entries.toList(growable: false);
    final lowest = boostedEntries.first;
    final highest = boostedEntries.last;
    final transferableWeight = min(bonusPercent, lowest.weight - 1);
    if (transferableWeight <= 0) {
      return this;
    }

    boostedEntries[0] = DeveloperGradeWeight(
      lowest.grade,
      lowest.weight - transferableWeight,
    );
    boostedEntries[boostedEntries.length - 1] = DeveloperGradeWeight(
      highest.grade,
      highest.weight + transferableWeight,
    );
    return DeveloperCandidateGradeWeights(List.unmodifiable(boostedEntries));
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
        ProductProject() => state.productCompletionCount(project.id),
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
