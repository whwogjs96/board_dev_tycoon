import '../models/developer.dart';
import '../models/developer_trait.dart';
import '../repositories/developer_trait_repository.dart';
import 'welfare_effect_calculator.dart';

abstract interface class DeveloperTraitEffectCalculator {
  Future<int> codePerSecondFor(Developer developer);
  Future<int> salaryFor(Developer developer);
  Future<int> stressFor(Developer developer);
  Future<int> totalClickCodePercent(Iterable<Developer> developers);
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  );
  Future<int> totalOperatingIncomePercent(Iterable<Developer> developers);
}

final class ActiveDeveloperTraitEffectCalculator
    implements DeveloperTraitEffectCalculator {
  const ActiveDeveloperTraitEffectCalculator(this._repository);

  final DeveloperTraitRepository _repository;

  @override
  Future<int> codePerSecondFor(Developer developer) async {
    final percent = await _totalPercentForDeveloper(
      developer,
      (effects) => effects.codeProductionPercent,
    );
    return _applySignedPercent(developer.codePerSecond, percent);
  }

  @override
  Future<int> salaryFor(Developer developer) async {
    final percent = await _totalPercentForDeveloper(
      developer,
      (effects) => effects.salaryPercent,
    );
    return _applySignedPercent(developer.salary, percent);
  }

  @override
  Future<int> stressFor(Developer developer) async {
    final bonus = await _totalPercentForDeveloper(
      developer,
      (effects) => effects.stressBonus,
    );
    return (developer.stress + bonus).clamp(0, 1 << 31);
  }

  @override
  Future<int> totalClickCodePercent(Iterable<Developer> developers) {
    return _totalPercentForDevelopers(
      developers,
      (effects) => effects.clickCodePercent,
    );
  }

  @override
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  ) {
    return _totalPercentForDevelopers(
      developers,
      (effects) => effects.maintenanceCodeReductionPercent,
    );
  }

  @override
  Future<int> totalOperatingIncomePercent(Iterable<Developer> developers) {
    return _totalPercentForDevelopers(
      developers,
      (effects) => effects.operatingIncomePercent,
    );
  }

  Future<int> _totalPercentForDeveloper(
    Developer developer,
    int Function(DeveloperTraitEffects effects) selector,
  ) async {
    if (developer.traitIds.isEmpty) {
      return 0;
    }
    final traits = await _traitMap();
    var total = 0;
    for (final traitId in developer.traitIds) {
      final trait = traits[traitId];
      if (trait == null) {
        continue;
      }
      total += selector(trait.effects);
    }
    return total;
  }

  Future<int> _totalPercentForDevelopers(
    Iterable<Developer> developers,
    int Function(DeveloperTraitEffects effects) selector,
  ) async {
    final traits = await _traitMap();
    var total = 0;
    for (final developer in developers) {
      for (final traitId in developer.traitIds) {
        final trait = traits[traitId];
        if (trait == null) {
          continue;
        }
        total += selector(trait.effects);
      }
    }
    return total;
  }

  Future<Map<String, DeveloperTrait>> _traitMap() async {
    final traits = await _repository.getTraits();
    return {for (final trait in traits) trait.id: trait};
  }
}

final class NoDeveloperTraitEffectCalculator
    implements DeveloperTraitEffectCalculator {
  const NoDeveloperTraitEffectCalculator();

  @override
  Future<int> codePerSecondFor(Developer developer) async =>
      developer.codePerSecond;

  @override
  Future<int> salaryFor(Developer developer) async => developer.salary;

  @override
  Future<int> stressFor(Developer developer) async => developer.stress;

  @override
  Future<int> totalClickCodePercent(Iterable<Developer> developers) async => 0;

  @override
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  ) async => 0;

  @override
  Future<int> totalOperatingIncomePercent(
    Iterable<Developer> developers,
  ) async => 0;
}

int _applySignedPercent(int base, int percent) {
  if (percent >= 0) {
    return applyPercentBonus(base, percent);
  }
  return applyPercentReduction(base, -percent);
}
