import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/active_event_effect.dart';
import 'package:board_dev_tycoon/domain/models/active_incentive.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProductionFlowCalculator', () {
    test('복지, 장비, 이벤트, 인센티브를 생산 흐름에 함께 반영한다', () async {
      final now = DateTime.utc(2026, 8, 28, 12);
      final calculator = ProductionFlowCalculator(
        _FakeDeveloperRepository([_developer]),
        _FakeProjectRepository([_product]),
        _FakeWelfareRepository([_welfare]),
        _FakeEquipmentRepository([_equipment]),
        _FakeActiveEventRepository([_event]),
        const _FixedDeveloperTraitCalculator(
          codeBonusPercent: 50,
          maintenanceReductionPercent: 20,
          operatingIncomePercent: 25,
        ),
        now: () => now,
      );
      final state = GameSessionState(
        runningProductCounts: const {'todo_saas': 1},
        hiredDevelopers: {_developer.id: _developer},
        ownedWelfareItemIds: const {'coffee_machine'},
        activeWelfareItemIds: const {'coffee_machine'},
        ownedEquipmentItemIds: const {'dev_pc'},
        activeEquipmentItemIds: const {'dev_pc'},
        equipmentLevels: const {'dev_pc': 2},
        activeEvents: {
          _event.id: ActiveEvent(
            definitionId: _event.id,
            startedAt: now.subtract(const Duration(seconds: 5)),
            endsAt: now.add(const Duration(seconds: 25)),
          ),
        },
        activeIncentives: {
          'sprint_bonus': ActiveIncentive(
            id: 'sprint_bonus',
            remainingSeconds: 30,
          ),
        },
      );

      final flow = await calculator.calculate(state);

      expect(flow.producedCode, 36);
      expect(flow.maintenanceRequiredCode, 8);
      expect(flow.maintainedCode, 8);
      expect(flow.projectInputCode, 28);
      expect(flow.potentialIncome, 50);
      expect(flow.operatingIncome, 50);
      expect(flow.payrollExpense, 2);
      expect(flow.payrollSalary, 120);
      expect(flow.payrollPeriodSeconds, 60);
      expect(flow.welfareExpense, 3);
      expect(flow.netIncome, 45);
    });
  });
}

final _developer = Developer(
  id: 'dev_1',
  name: '김도현',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 10,
  salary: 120,
  stress: 0,
  hireCost: 100,
);

final _product = ProductProject(
  id: 'todo_saas',
  name: '할 일 SaaS',
  description: '',
  grade: ProjectGrade.d,
  requiredCode: 500,
  incomePerSecond: 40,
  maintenanceCodePerSecond: 10,
  requiredParts: const {DeveloperPart.web: 1},
);

final _welfare = WelfareItem(
  id: 'coffee_machine',
  name: '커피 머신',
  description: '',
  purchaseCost: 100,
  welfareScore: 1,
  upkeepCostPerSecond: 3,
  effects: [
    WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 20),
  ],
);

final _equipment = EquipmentItem(
  id: 'dev_pc',
  name: '개발 PC',
  description: '',
  purchaseCost: 100,
  baseUpgradeCost: 50,
  maxLevel: 3,
  effects: [
    WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 10),
  ],
);

final _event = ActiveEventDefinition(
  id: 'deep_focus',
  name: '딥 포커스',
  description: '',
  trigger: ActiveEventTrigger.always,
  acceptLimit: const Duration(seconds: 10),
  duration: const Duration(seconds: 30),
  weight: 1,
  effects: const [
    ActiveEventEffect(
      type: ActiveEventEffectType.developerCodePercent,
      value: 20,
    ),
  ],
);

final class _FixedDeveloperTraitCalculator
    implements DeveloperTraitEffectCalculator {
  const _FixedDeveloperTraitCalculator({
    this.codeBonusPercent = 0,
    this.maintenanceReductionPercent = 0,
    this.operatingIncomePercent = 0,
  });

  final int codeBonusPercent;
  final int maintenanceReductionPercent;
  final int operatingIncomePercent;

  @override
  Future<int> codePerSecondFor(Developer developer) async {
    return developer.codePerSecond * (100 + codeBonusPercent) ~/ 100;
  }

  @override
  Future<int> salaryFor(Developer developer) async {
    return developer.salary;
  }

  @override
  Future<int> stressFor(Developer developer) async {
    return developer.stress;
  }

  @override
  Future<int> totalClickCodePercent(Iterable<Developer> developers) async => 0;

  @override
  Future<int> totalMaintenanceCodeReductionPercent(
    Iterable<Developer> developers,
  ) async {
    return maintenanceReductionPercent;
  }

  @override
  Future<int> totalOperatingIncomePercent(
    Iterable<Developer> developers,
  ) async {
    return operatingIncomePercent;
  }
}

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<Developer?> getDeveloperById(String id) async {
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    return developers;
  }
}

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects);

  final List<Project> projects;

  @override
  Future<Project?> getProjectById(String id) async {
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async {
    return projects;
  }

  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async {
    return projects.whereType<OutsourceProject>().toList(growable: false);
  }

  @override
  Future<List<ProductProject>> getProductProjects() async {
    return projects.whereType<ProductProject>().toList(growable: false);
  }
}

final class _FakeWelfareRepository implements WelfareRepository {
  const _FakeWelfareRepository(this.items);

  final List<WelfareItem> items;

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
  }
}

final class _FakeEquipmentRepository implements EquipmentRepository {
  const _FakeEquipmentRepository(this.items);

  final List<EquipmentItem> items;

  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async {
    return items;
  }
}

final class _FakeActiveEventRepository implements ActiveEventRepository {
  const _FakeActiveEventRepository(this.events);

  final List<ActiveEventDefinition> events;

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }
    return null;
  }

  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async {
    return events;
  }
}
