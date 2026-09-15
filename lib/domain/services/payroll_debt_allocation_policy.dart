import '../models/developer_grade.dart';
import '../models/payroll_priority.dart';

final class PayrollDebtDue {
  const PayrollDebtDue({
    required this.developerId,
    required this.grade,
    required this.salary,
    required this.amount,
  });

  final String developerId;
  final DeveloperGrade grade;
  final int salary;
  final int amount;
}

final class PayrollDebtAllocationResult {
  const PayrollDebtAllocationResult({
    required this.debtIncreases,
    required this.nextCredits,
  });

  final Map<String, int> debtIncreases;
  final Map<String, int> nextCredits;
}

/// Applies the single payroll-debt allocation rule used by every settlement.
final class PayrollDebtAllocationPolicy {
  const PayrollDebtAllocationPolicy();

  PayrollDebtAllocationResult allocate({
    required List<PayrollDebtDue> dues,
    required int shortage,
    required Map<String, PayrollPriority> priorities,
    required Map<String, int> previousCredits,
  }) {
    final dueIds = dues.map((due) => due.developerId).toSet();
    final nextCredits = <String, int>{
      for (final entry in previousCredits.entries)
        if (dueIds.contains(entry.key) && entry.value != 0)
          entry.key: entry.value,
    };
    if (shortage <= 0 || dues.isEmpty) {
      return PayrollDebtAllocationResult(
        debtIncreases: const {},
        nextCredits: Map.unmodifiable(nextCredits),
      );
    }

    var remaining = shortage;
    final allocations = <String, int>{};
    for (final priority in _debtPriorityOrder) {
      if (remaining <= 0) {
        break;
      }
      final group = dues
          .where(
            (due) =>
                due.amount > 0 &&
                (priorities[due.developerId] ?? PayrollPriority.normal) ==
                    priority,
          )
          .toList(growable: false);
      if (group.isEmpty) {
        continue;
      }

      final groupDue = group.fold<int>(0, (sum, due) => sum + due.amount);
      final amount = remaining < groupDue ? remaining : groupDue;
      final groupAllocations = amount == groupDue
          ? {for (final due in group) due.developerId: due.amount}
          : _allocateWithinSamePriority(group, amount, nextCredits);
      allocations.addAll(groupAllocations);
      remaining -= amount;
    }

    nextCredits.removeWhere((_, credit) => credit == 0);
    return PayrollDebtAllocationResult(
      debtIncreases: Map.unmodifiable(allocations),
      nextCredits: Map.unmodifiable(nextCredits),
    );
  }

  Map<String, int> _allocateWithinSamePriority(
    List<PayrollDebtDue> dues,
    int amount,
    Map<String, int> credits,
  ) {
    final totalWeight = dues.fold<int>(0, (sum, due) => sum + _weightFor(due));
    final allocations = <String, int>{};
    final candidates = <_AllocationCandidate>[];
    var assigned = 0;

    for (final due in dues) {
      final score = amount * _weightFor(due) + (credits[due.developerId] ?? 0);
      final base = _floorDivide(score, totalWeight).clamp(0, due.amount);
      allocations[due.developerId] = base;
      assigned += base;
      candidates.add(
        _AllocationCandidate(
          due: due,
          residualScore: score - base * totalWeight,
        ),
      );
    }

    var overassigned = assigned - amount;
    while (overassigned > 0) {
      final allocated =
          candidates
              .where(
                (candidate) =>
                    (allocations[candidate.due.developerId] ?? 0) > 0,
              )
              .toList(growable: false)
            ..sort(_compareRemovalCandidate);
      if (allocated.isEmpty) {
        break;
      }
      for (final candidate in allocated) {
        if (overassigned <= 0) {
          break;
        }
        final id = candidate.due.developerId;
        allocations[id] = (allocations[id] ?? 0) - 1;
        candidate.residualScore += totalWeight;
        overassigned -= 1;
      }
    }

    var unassigned = amount - allocations.values.fold<int>(0, (a, b) => a + b);
    while (unassigned > 0) {
      final eligible =
          candidates
              .where(
                (candidate) =>
                    (allocations[candidate.due.developerId] ?? 0) <
                    candidate.due.amount,
              )
              .toList(growable: false)
            ..sort(_compareCandidate);
      if (eligible.isEmpty) {
        break;
      }
      for (final candidate in eligible) {
        if (unassigned <= 0) {
          break;
        }
        final id = candidate.due.developerId;
        allocations[id] = (allocations[id] ?? 0) + 1;
        candidate.residualScore -= totalWeight;
        unassigned -= 1;
      }
    }

    for (final candidate in candidates) {
      final credit = candidate.residualScore;
      if (credit == 0) {
        credits.remove(candidate.due.developerId);
      } else {
        credits[candidate.due.developerId] = credit;
      }
    }
    allocations.removeWhere((_, value) => value <= 0);
    return allocations;
  }
}

final _debtPriorityOrder = <PayrollPriority>[
  PayrollPriority.early,
  PayrollPriority.normal,
  PayrollPriority.protected,
];

final class _AllocationCandidate {
  _AllocationCandidate({required this.due, required this.residualScore});

  final PayrollDebtDue due;
  int residualScore;
}

int _floorDivide(int numerator, int denominator) {
  final quotient = numerator ~/ denominator;
  final remainder = numerator % denominator;
  return numerator < 0 && remainder != 0 ? quotient - 1 : quotient;
}

int _weightFor(PayrollDebtDue due) => due.salary > 0 ? due.salary : due.amount;

int _compareCandidate(_AllocationCandidate a, _AllocationCandidate b) {
  final residual = b.residualScore.compareTo(a.residualScore);
  if (residual != 0) {
    return residual;
  }
  final grade = _gradeRank(a.due.grade).compareTo(_gradeRank(b.due.grade));
  if (grade != 0) {
    return grade;
  }
  final salary = a.due.salary.compareTo(b.due.salary);
  if (salary != 0) {
    return salary;
  }
  return a.due.developerId.compareTo(b.due.developerId);
}

int _compareRemovalCandidate(_AllocationCandidate a, _AllocationCandidate b) {
  final residual = a.residualScore.compareTo(b.residualScore);
  if (residual != 0) {
    return residual;
  }
  return _compareCandidate(a, b);
}

int _gradeRank(DeveloperGrade grade) {
  return switch (grade) {
    DeveloperGrade.d => 0,
    DeveloperGrade.c => 1,
    DeveloperGrade.b => 2,
    DeveloperGrade.a => 3,
    DeveloperGrade.s => 4,
  };
}
