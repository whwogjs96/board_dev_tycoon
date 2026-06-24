import 'developer_grade.dart';
import 'developer_part.dart';

final class Developer {
  Developer({
    required this.id,
    required this.name,
    required this.grade,
    required Set<DeveloperPart> parts,
    required this.codePerSecond,
    required this.salary,
    required this.stress,
    required this.hireCost,
    List<String> traitIds = const [],
  }) : parts = Set.unmodifiable(parts),
       traitIds = List.unmodifiable(traitIds) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '개발자 ID는 비어 있을 수 없습니다.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', '개발자 이름은 비어 있을 수 없습니다.');
    }
    if (this.parts.isEmpty) {
      throw ArgumentError.value(parts, 'parts', '개발자는 최소 하나의 개발 파트가 필요합니다.');
    }
    if (codePerSecond <= 0) {
      throw ArgumentError.value(
        codePerSecond,
        'codePerSecond',
        '초당 코드 생산량은 0보다 커야 합니다.',
      );
    }
    if (salary < 0) {
      throw ArgumentError.value(salary, 'salary', '월급은 음수일 수 없습니다.');
    }
    if (stress < 0) {
      throw ArgumentError.value(stress, 'stress', '스트레스는 음수일 수 없습니다.');
    }
    if (hireCost < 0) {
      throw ArgumentError.value(hireCost, 'hireCost', '고용 비용은 음수일 수 없습니다.');
    }

    final uniqueTraitIds = <String>{};
    for (final traitId in this.traitIds) {
      if (traitId.trim().isEmpty) {
        throw ArgumentError.value(traitIds, 'traitIds', '특성 ID는 비어 있을 수 없습니다.');
      }
      if (!uniqueTraitIds.add(traitId)) {
        throw ArgumentError.value(
          traitIds,
          'traitIds',
          '중복된 특성 ID가 있습니다: $traitId',
        );
      }
    }
  }

  final String id;
  final String name;
  final DeveloperGrade grade;
  final Set<DeveloperPart> parts;
  final int codePerSecond;
  final int salary;
  final int stress;
  final int hireCost;
  final List<String> traitIds;

  bool supports(DeveloperPart part) => parts.contains(part);
}
