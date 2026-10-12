import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/active_event_effect.dart';
import 'package:board_dev_tycoon/domain/models/active_incentive.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/auto_code_production_service.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/economy_expense_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/game_tick_service.dart';
import 'package:board_dev_tycoon/domain/services/offline_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameTickService와 OfflineSettlementService', () {
    test('온라인 틱은 생산과 수익을 반영한 뒤 복지비와 급여를 정산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 0,
          welfareScore: 10,
          hiredDeveloperIds: const {'web_dev'},
          runningProductCounts: const {'small_product': 1},
          ownedWelfareItemIds: const {'code_boost'},
          activeWelfareItemIds: const {'code_boost'},
        ),
        projects: [_smallProduct],
        welfareItems: [_codeBoostWelfare],
        now: DateTime.utc(2026, 7, 28, 12),
      );

      final result = await context.gameTickService.tick();

      expect(result.productionResult.operatingIncome, 10);
      expect(result.expenseResult.welfareResult.paid, 2);
      expect(result.expenseResult.payrollResult.paid, 1);
      expect(context.session.currentState.money, 7);
      expect(context.session.currentState.activeWelfareItemIds, {'code_boost'});
      expect(context.session.currentState.payrollDebts, isEmpty);

      context.dispose();
    });

    test('오프라인 정산은 최대 12시간까지만 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(),
        now: DateTime.utc(2026, 7, 28, 12),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 27, 12),
      );

      expect(result.elapsed, const Duration(hours: 24));
      expect(result.appliedElapsed, const Duration(hours: 12));
      expect(result.wasCapped, isTrue);

      context.dispose();
    });

    test('지정 구간 정산은 현재 시각 대신 전달받은 복귀 시각을 사용한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'long_outsource',
          hiredDeveloperIds: const {'web_dev'},
        ),
        projects: [_longOutsource],
        now: DateTime.utc(2026, 7, 28, 18),
      );

      final result = await context.service.settlePeriod(
        from: DateTime.utc(2026, 7, 28, 12),
        until: DateTime.utc(2026, 7, 28, 12, 0, 3),
      );

      expect(result.elapsed, const Duration(seconds: 3));
      expect(result.producedCode, 15);
      expect(result.payrollPaid, 3);

      context.dispose();
    });

    test('복귀 시 자동 코드와 급여를 경과 시간만큼 정산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 80},
          hiredDeveloperIds: const {'web_dev'},
        ),
        now: DateTime.utc(2026, 7, 28, 12, 0, 10),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.appliedElapsed, const Duration(seconds: 10));
      expect(result.producedCode, 50);
      expect(result.appliedCode, 20);
      expect(result.completedProject, isTrue);
      expect(result.payrollExpense, 10);
      expect(result.payrollPaid, 10);
      expect(context.session.currentState.activeProjectId, isNull);
      expect(context.session.currentState.money, 390);
      expect(
        context.session.currentState.outsourceCompletionCount('landing_page'),
        1,
      );

      context.dispose();
    });

    test('오프라인 일괄 정산과 온라인 1초 정산의 급여 총액이 같다', () async {
      final initialState = GameSessionState(
        money: 1000,
        hiredDeveloperIds: const {'fractional_dev'},
      );
      final offline = _TestContext(
        initialState: initialState,
        developers: [_fractionalPayrollDeveloper],
        now: DateTime.utc(2026, 7, 28, 12, 1),
      );
      final online = _TestContext(
        initialState: initialState,
        developers: [_fractionalPayrollDeveloper],
        now: DateTime.utc(2026, 7, 28, 12, 1),
      );

      final offlineResult = await offline.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );
      var onlineExpense = 0;
      for (var second = 0; second < 60; second += 1) {
        onlineExpense += (await online.economyExpenseSettlementService.settle(
          const Duration(seconds: 1),
        )).payrollResult.expense;
      }

      expect(offlineResult.payrollExpense, 100);
      expect(onlineExpense, offlineResult.payrollExpense);
      expect(online.session.currentState.money, 900);
      expect(offline.session.currentState.money, 900);

      online.dispose();
      offline.dispose();
    });

    test('체불 속도 감소 효과는 온라인과 오프라인 정산에서 같은 체불액을 만든다', () async {
      final initialState = GameSessionState(
        hiredDeveloperIds: const {'web_dev'},
        ownedEquipmentItemIds: const {'debt_reduction'},
        activeEquipmentItemIds: const {'debt_reduction'},
        equipmentLevels: const {'debt_reduction': 1},
      );
      final offline = _TestContext(
        initialState: initialState,
        equipmentItems: [_debtReductionEquipment],
        now: DateTime.utc(2026, 7, 28, 12, 1),
      );
      final online = _TestContext(
        initialState: initialState,
        equipmentItems: [_debtReductionEquipment],
        now: DateTime.utc(2026, 7, 28, 12, 1),
      );

      await offline.service.settleFrom(DateTime.utc(2026, 7, 28, 12));
      for (var second = 0; second < 60; second += 1) {
        await online.autoCodeProductionService.tick();
        await online.economyExpenseSettlementService.settle(
          const Duration(seconds: 1),
        );
      }

      expect(
        offline.session.currentState.payrollDebts['web_dev']?.unpaidAmount,
        30,
      );
      expect(
        online.session.currentState.payrollDebts['web_dev']?.unpaidAmount,
        30,
      );
      expect(offline.session.currentState.activeEquipmentItemIds, {
        'debt_reduction',
      });
      expect(online.session.currentState.activeEquipmentItemIds, {
        'debt_reduction',
      });

      online.dispose();
      offline.dispose();
    });

    test('복귀 시 남은 인센티브 시간까지만 생산 보너스를 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'landing_page',
          projectProgress: const {'landing_page': 80},
          hiredDeveloperIds: const {'web_dev'},
          activeIncentives: {
            'sprint_bonus': ActiveIncentive(
              id: 'sprint_bonus',
              remainingSeconds: 5,
            ),
          },
        ),
        now: DateTime.utc(2026, 7, 28, 12, 0, 10),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.producedCode, 60);
      expect(result.appliedCode, 20);
      expect(result.completedProject, isTrue);
      expect(context.session.currentState.activeIncentives, isEmpty);

      context.dispose();
    });

    test('개발 프로젝트 완료 뒤 남은 시간부터 운영 수익을 정산한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 100,
          activeProjectId: 'small_product',
          hiredDeveloperIds: const {'web_dev'},
        ),
        projects: [_smallProduct],
        now: DateTime.utc(2026, 7, 28, 12, 0, 5),
      );
      final revision = context.session.revision;

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.producedCode, 25);
      expect(result.maintainedCode, 3);
      expect(result.appliedCode, 10);
      expect(result.operatingIncome, 30);
      expect(result.payrollExpense, 5);
      expect(
        context.session.currentState.runningProductCount('small_product'),
        1,
      );
      expect(
        context.session.currentState.productCompletionCount('small_product'),
        1,
      );
      expect(context.session.currentState.money, 125);
      expect(context.session.revision, revision + 1);

      context.dispose();
    });

    test('자금 부족으로 복지가 중단되면 이후 생산에서 복지 효과를 제외한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 5,
          welfareScore: 10,
          activeProjectId: 'long_outsource',
          hiredDeveloperIds: const {'web_dev'},
          ownedWelfareItemIds: const {'code_boost'},
          activeWelfareItemIds: const {'code_boost'},
        ),
        projects: [_longOutsource],
        welfareItems: [_codeBoostWelfare],
        now: DateTime.utc(2026, 7, 28, 12, 0, 3),
      );
      final notifications = <WelfareExpenseNotification>[];
      final subscription = context.welfareExpenseService.notifications.listen(
        notifications.add,
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );
      await Future<void>.delayed(Duration.zero);

      expect(result.producedCode, 25);
      expect(result.appliedCode, 25);
      expect(result.welfareUpkeepCost, 4);
      expect(result.welfarePaid, 2);
      expect(result.disabledWelfareItemIds, {'code_boost'});
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);
      expect(context.session.currentState.money, 0);
      expect(notifications, hasLength(1));
      expect(notifications.single.disabledWelfareItems.single.id, 'code_boost');

      await subscription.cancel();
      context.dispose();
    });

    test('퇴사 카운트다운이 끝나면 이후 시간에는 해당 개발자가 생산하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'long_outsource',
          hiredDeveloperIds: const {'web_dev'},
          payrollDebts: const {
            'web_dev': PayrollDebtState(
              unpaidAmount: 120,
              resignationCountdownSeconds: 2,
            ),
          },
        ),
        projects: [_longOutsource],
        now: DateTime.utc(2026, 7, 28, 12, 0, 4),
      );

      final result = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(result.producedCode, 10);
      expect(result.appliedCode, 10);
      expect(result.payrollExpense, 2);
      expect(result.payrollUnpaid, 2);
      expect(result.resignedDeveloperIds, ['web_dev']);
      expect(context.session.currentState.hiredDeveloperIds, isEmpty);

      context.dispose();
    });

    test('액티브 이벤트는 온라인 틱에만 적용하고 오프라인 정산에는 적용하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          hiredDeveloperIds: const {'web_dev'},
          activeEvents: {
            _codeRushEvent.id: ActiveEvent(
              definitionId: _codeRushEvent.id,
              startedAt: DateTime.utc(2026, 7, 28, 12),
              endsAt: DateTime.utc(2100),
            ),
          },
        ),
        activeEvents: [_codeRushEvent],
        now: DateTime.utc(2026, 7, 28, 12, 0, 10),
      );

      final online = await context.gameTickService.tick();
      final offline = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12),
      );

      expect(online.productionResult.producedCode, 10);
      expect(offline.producedCode, 50);
      expect(context.session.currentState.progressFor('landing_page'), 60);
      expect(context.session.currentState.activeEvents, hasLength(1));

      context.dispose();
    });

    test('저장 시각이 없거나 미래면 정산하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(money: 100),
        now: DateTime.utc(2026, 7, 28, 12),
      );

      final noSave = await context.service.settleFrom(null);
      final futureSave = await context.service.settleFrom(
        DateTime.utc(2026, 7, 28, 12, 0, 1),
      );

      expect(noSave.didSettle, isFalse);
      expect(futureSave.didSettle, isFalse);
      expect(context.session.currentState.money, 100);

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    required DateTime now,
    List<Developer>? developers,
    List<Project>? projects,
    List<WelfareItem> welfareItems = const [],
    List<EquipmentItem> equipmentItems = const [],
    List<ActiveEventDefinition> activeEvents = const [],
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final developerRepository = _FakeDeveloperRepository(
      developers ?? _developers,
    );
    final projectRepository = _FakeProjectRepository(projects ?? _projects);
    final welfareRepository = _FakeWelfareRepository(welfareItems);
    final equipmentRepository = _FakeEquipmentRepository(equipmentItems);
    final welfareEffectCalculator = ActiveWelfareEffectCalculator(
      session,
      welfareRepository,
      equipmentRepository,
    );
    final writeCodeUseCase = WriteCodeUseCase(projectRepository, session);
    autoCodeProductionService = AutoCodeProductionService(
      session,
      writeCodeUseCase,
      productionFlowCalculator: ProductionFlowCalculator(
        developerRepository,
        projectRepository,
        welfareRepository,
        equipmentRepository,
        _FakeActiveEventRepository(activeEvents),
        const NoDeveloperTraitEffectCalculator(),
      ),
    );
    payrollExpenseService = PayrollExpenseService(
      session,
      developerRepository,
      welfareEffectCalculator: welfareEffectCalculator,
    );
    welfareExpenseService = WelfareExpenseService(session, welfareRepository);
    economyExpenseSettlementService = EconomyExpenseSettlementService(
      payrollExpenseService,
      welfareExpenseService,
    );
    gameTickService = GameTickService(
      autoCodeProductionService,
      economyExpenseSettlementService,
    );
    service = OfflineSettlementService(gameTickService, now: () => now);
  }

  late final InMemoryGameSessionRepository session;
  late final AutoCodeProductionService autoCodeProductionService;
  late final PayrollExpenseService payrollExpenseService;
  late final WelfareExpenseService welfareExpenseService;
  late final EconomyExpenseSettlementService economyExpenseSettlementService;
  late final GameTickService gameTickService;
  late final OfflineSettlementService service;

  void dispose() {
    gameTickService.dispose();
    autoCodeProductionService.dispose();
    economyExpenseSettlementService.dispose();
    payrollExpenseService.dispose();
    welfareExpenseService.dispose();
    session.dispose();
  }
}

const _codeRushEvent = ActiveEventDefinition(
  id: 'code_rush',
  name: '몰입 코딩',
  description: '',
  trigger: ActiveEventTrigger.always,
  acceptLimit: Duration(seconds: 20),
  duration: Duration(seconds: 60),
  weight: 1,
  effects: [
    ActiveEventEffect(
      type: ActiveEventEffectType.developerCodePercent,
      value: 100,
    ),
  ],
);

final _developers = <Developer>[
  Developer(
    id: 'web_dev',
    name: '김도현',
    grade: DeveloperGrade.d,
    parts: const {DeveloperPart.web},
    codePerSecond: 5,
    salary: 60,
    stress: 0,
    hireCost: 100,
  ),
];

final _fractionalPayrollDeveloper = Developer(
  id: 'fractional_dev',
  name: '최윤서',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 5,
  salary: 100,
  stress: 0,
  hireCost: 100,
);

final _projects = <Project>[
  OutsourceProject(
    id: 'landing_page',
    name: '랜딩 페이지 제작',
    description: '',
    grade: ProjectGrade.d,
    requiredCode: 100,
    difficulty: ProjectDifficulty.beginner,
    rewardMoney: 300,
  ),
];

final _smallProduct = ProductProject(
  id: 'small_product',
  name: '작은 개발 프로젝트',
  description: '',
  grade: ProjectGrade.d,
  requiredCode: 10,
  incomePerSecond: 10,
  maintenanceCodePerSecond: 1,
  requiredParts: const {DeveloperPart.web: 1},
);

final _longOutsource = OutsourceProject(
  id: 'long_outsource',
  name: '장기 외주',
  description: '',
  grade: ProjectGrade.d,
  requiredCode: 1000,
  difficulty: ProjectDifficulty.beginner,
  rewardMoney: 100,
);

final _codeBoostWelfare = WelfareItem(
  id: 'code_boost',
  name: '코드 생산 복지',
  description: '',
  purchaseCost: 100,
  welfareScore: 10,
  upkeepCostPerSecond: 2,
  effects: [
    WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 100),
  ],
);

final _debtReductionEquipment = EquipmentItem(
  id: 'debt_reduction',
  name: '체불 완화 장비',
  description: '',
  purchaseCost: 100,
  baseUpgradeCost: 100,
  maxLevel: 1,
  effects: [
    WelfareEffect(type: WelfareEffectType.payrollDebtSpeedPercent, value: 50),
  ],
);

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository(this.developers);

  final List<Developer> developers;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    return developers;
  }

  @override
  Future<Developer?> getDeveloperById(String id) async {
    for (final developer in developers) {
      if (developer.id == id) {
        return developer;
      }
    }
    return null;
  }
}

final class _FakeProjectRepository implements ProjectRepository {
  const _FakeProjectRepository(this.projects);

  final List<Project> projects;

  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async {
    return projects;
  }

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
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    return items;
  }

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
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
