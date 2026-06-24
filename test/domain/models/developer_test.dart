import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Developer', () {
    test('개발자 능력치와 지원 파트를 표현한다', () {
      final parts = {DeveloperPart.android, DeveloperPart.ios};
      final traitIds = ['cross_platform'];
      final developer = Developer(
        id: 'jo_seonghun',
        name: '조성훈',
        grade: DeveloperGrade.a,
        parts: parts,
        codePerSecond: 110,
        salary: 6200,
        stress: 90,
        hireCost: 26000,
        traitIds: traitIds,
      );

      parts.clear();
      traitIds.clear();

      expect(developer.supports(DeveloperPart.android), isTrue);
      expect(developer.supports(DeveloperPart.ios), isTrue);
      expect(developer.parts, hasLength(2));
      expect(developer.traitIds, ['cross_platform']);
    });

    test('개발 파트가 없으면 생성할 수 없다', () {
      expect(() => _developer(parts: const {}), throwsArgumentError);
    });

    test('코드 생산량은 0보다 커야 한다', () {
      expect(() => _developer(codePerSecond: 0), throwsArgumentError);
    });

    test('월급, 스트레스, 고용 비용은 음수일 수 없다', () {
      expect(() => _developer(salary: -1), throwsArgumentError);
      expect(() => _developer(stress: -1), throwsArgumentError);
      expect(() => _developer(hireCost: -1), throwsArgumentError);
    });

    test('특성 ID는 비어 있거나 중복될 수 없다', () {
      expect(() => _developer(traitIds: const ['']), throwsArgumentError);
      expect(
        () => _developer(traitIds: const ['fast', 'fast']),
        throwsArgumentError,
      );
    });
  });
}

Developer _developer({
  Set<DeveloperPart> parts = const {DeveloperPart.web},
  int codePerSecond = 10,
  int salary = 100,
  int stress = 0,
  int hireCost = 200,
  List<String> traitIds = const [],
}) {
  return Developer(
    id: 'kim_minjun',
    name: '김민준',
    grade: DeveloperGrade.d,
    parts: parts,
    codePerSecond: codePerSecond,
    salary: salary,
    stress: stress,
    hireCost: hireCost,
    traitIds: traitIds,
  );
}
