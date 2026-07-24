import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/developer_trait.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_trait_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActiveDeveloperTraitEffectCalculator', () {
    test('개발자별 코드, 월급, 스트레스 효과를 반영한다', () async {
      final calculator = ActiveDeveloperTraitEffectCalculator(
        _FakeDeveloperTraitRepository(_traits),
      );

      expect(await calculator.codePerSecondFor(_developer), 12);
      expect(await calculator.salaryFor(_developer), 80);
      expect(await calculator.stressFor(_developer), 7);
    });

    test('고용 개발자들의 공통 특성 효과를 합산한다', () async {
      final calculator = ActiveDeveloperTraitEffectCalculator(
        _FakeDeveloperTraitRepository(_traits),
      );

      expect(await calculator.totalClickCodePercent([_developer]), 3);
      expect(
        await calculator.totalMaintenanceCodeReductionPercent([_developer]),
        4,
      );
      expect(await calculator.totalOperatingIncomePercent([_developer]), 5);
    });

    test('정의되지 않은 특성 ID는 무시한다', () async {
      final calculator = ActiveDeveloperTraitEffectCalculator(
        _FakeDeveloperTraitRepository(_traits),
      );
      final developer = Developer(
        id: 'unknown_trait_dev',
        name: '김도윤',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 10,
        salary: 100,
        stress: 2,
        hireCost: 100,
        traitIds: const ['unknown_trait'],
      );

      expect(await calculator.codePerSecondFor(developer), 10);
      expect(await calculator.salaryFor(developer), 100);
      expect(await calculator.stressFor(developer), 2);
    });
  });
}

final _developer = Developer(
  id: 'trait_dev',
  name: '이하준',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 10,
  salary: 100,
  stress: 2,
  hireCost: 100,
  traitIds: const ['balanced_trait'],
);

final _traits = <DeveloperTrait>[
  DeveloperTrait(
    id: 'balanced_trait',
    name: '균형 특성',
    description: '',
    effects: const DeveloperTraitEffects(
      codeProductionPercent: 20,
      salaryPercent: -20,
      stressBonus: 5,
      clickCodePercent: 3,
      maintenanceCodeReductionPercent: 4,
      operatingIncomePercent: 5,
    ),
  ),
];

final class _FakeDeveloperTraitRepository implements DeveloperTraitRepository {
  const _FakeDeveloperTraitRepository(this.traits);

  final List<DeveloperTrait> traits;

  @override
  Future<List<DeveloperTrait>> getTraits({bool forceRefresh = false}) async {
    return traits;
  }

  @override
  Future<DeveloperTrait?> getTraitById(String id) async {
    for (final trait in traits) {
      if (trait.id == id) {
        return trait;
      }
    }
    return null;
  }
}
