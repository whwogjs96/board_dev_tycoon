final class DeveloperTrait {
  DeveloperTrait({
    required this.id,
    required this.name,
    required this.description,
    this.effects = const DeveloperTraitEffects(),
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', '특성 ID는 비어 있을 수 없습니다.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', '특성 이름은 비어 있을 수 없습니다.');
    }
  }

  final String id;
  final String name;
  final String description;
  final DeveloperTraitEffects effects;
}

final class DeveloperTraitEffects {
  const DeveloperTraitEffects({
    this.codeProductionPercent = 0,
    this.salaryPercent = 0,
    this.stressBonus = 0,
    this.clickCodePercent = 0,
    this.maintenanceCodeReductionPercent = 0,
    this.operatingIncomePercent = 0,
  });

  final int codeProductionPercent;
  final int salaryPercent;
  final int stressBonus;
  final int clickCodePercent;
  final int maintenanceCodeReductionPercent;
  final int operatingIncomePercent;
}
