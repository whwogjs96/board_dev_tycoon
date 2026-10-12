import 'dart:async';

import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/developer_trait.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/payroll_debt_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_trait_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/game_session_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/active_event_spawn_service.dart';
import 'package:board_dev_tycoon/domain/services/auto_code_production_service.dart';
import 'package:board_dev_tycoon/domain/services/developer_trait_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/services/economy_expense_settlement_service.dart';
import 'package:board_dev_tycoon/domain/services/payroll_expense_service.dart';
import 'package:board_dev_tycoon/domain/services/production_flow_calculator.dart';
import 'package:board_dev_tycoon/domain/services/unlock_condition_evaluator.dart';
import 'package:board_dev_tycoon/domain/services/welfare_expense_service.dart';
import 'package:board_dev_tycoon/domain/use_cases/active_event_use_cases.dart';
import 'package:board_dev_tycoon/domain/use_cases/developer_employment_use_cases.dart';
import 'package:board_dev_tycoon/domain/use_cases/equipment_use_cases.dart';
import 'package:board_dev_tycoon/domain/use_cases/generate_developer_candidates_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/repay_payroll_debt_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/start_project_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_activation_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_purchase_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _Catalog catalog;
  late InMemoryGameSessionRepository session;
  setUp(() {
    catalog = _Catalog();
    session = InMemoryGameSessionRepository(
      initialState: GameSessionState(money: 1000),
    );
  });
  tearDown(() => session.dispose());

  HireDeveloperUseCase hire() => HireDeveloperUseCase(
    catalog,
    session,
    developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
      catalog,
    ),
  );
  PayrollExpenseService payroll() => PayrollExpenseService(
    session,
    catalog,
    developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
      catalog,
    ),
  );
  RepayPayrollDebtUseCase repayPayrollDebt() => RepayPayrollDebtUseCase(
    session,
    catalog,
    developerTraitEffectCalculator: ActiveDeveloperTraitEffectCalculator(
      catalog,
    ),
  );

  test('새로고침 재계산은 비용을 한 번만 차감하고 실패하면 원본을 보존한다', () async {
    final generator = GenerateDeveloperCandidatesUseCase(
      catalog,
      catalog,
      session,
      nextRandomInt: (_) => 0,
    );
    final gate = catalog.pause('developers');
    final pending = generator.execute(forceRefresh: true, refreshCost: 100);
    await gate.entered.future;
    session.save(session.currentState.copyWith(money: 1500));
    gate.release.complete();
    await pending;
    expect(session.currentState.money, 1400);
    expect(session.currentState.developerCandidateGeneration, 1);
    final before = session.currentState;
    final failureGate = catalog.pause('developers');
    final failed = generator.execute(forceRefresh: true, refreshCost: 100);
    final expectation = expectLater(failed, throwsStateError);
    await failureGate.entered.future;
    failureGate.release.completeError(StateError('catalog failed'));
    await expectation;
    expect(identical(session.currentState, before), isTrue);
  });

  test('고용 검사 중 들어온 수익을 보존한다', () async {
    final gate = catalog.pause('traits');
    final pending = hire().executeDeveloper(_developer);
    await gate.entered.future;
    session.save(session.currentState.copyWith(money: 1500));
    gate.release.complete();
    expect((await pending).isHired, isTrue);
    expect(session.currentState.money, 1400);
    expect(session.currentState.hiredDeveloperIds, {_developer.id});
  });

  test('동시 고용은 자금과 중복 여부를 다시 검사한다', () async {
    session.save(GameSessionState(money: 150));
    final useCase = hire();
    final results = await Future.wait([
      useCase.executeDeveloper(_developer),
      useCase.executeDeveloper(_otherDeveloper),
    ]);
    expect(results.where((r) => r.isHired), hasLength(1));
    expect(
      results.where((r) => r.status == HireDeveloperStatus.notEnoughMoney),
      hasLength(1),
    );
    expect(session.currentState.money, 50);
    session.save(GameSessionState(money: 1000));
    final duplicates = await Future.wait([
      useCase.executeDeveloper(_developer),
      useCase.executeDeveloper(_developer),
    ]);
    expect(duplicates.where((r) => r.isHired), hasLength(1));
    expect(session.currentState.money, 900);
  });

  test('계산 중 사라진 채용 후보는 고용할 수 없다', () async {
    session.save(
      GameSessionState(money: 1000, developerCandidates: [_developer]),
    );
    final gate = catalog.pause('traits');
    final pending = hire().executeDeveloper(_developer, requireCandidate: true);
    await gate.entered.future;
    session.save(
      session.currentState.copyWith(developerCandidates: [_otherDeveloper]),
    );
    gate.release.complete();
    expect((await pending).status, HireDeveloperStatus.notFound);
    expect(session.currentState.money, 1000);
  });

  test('고용 한도가 마지막 한 자리면 동시 고용 중 하나만 성공한다', () async {
    final useCase = HireDeveloperUseCase(catalog, session, baseHireCapacity: 1);
    final results = await Future.wait([
      useCase.executeDeveloper(_developer),
      useCase.executeDeveloper(_otherDeveloper),
    ]);
    expect(results.where((r) => r.isHired), hasLength(1));
    expect(
      results.where((r) => r.status == HireDeveloperStatus.officeFull),
      hasLength(1),
    );
  });

  test('급여 계산 중 해고된 직원을 되살리거나 급여를 차감하지 않는다', () async {
    session.save(
      GameSessionState(
        money: 1000,
        hiredDevelopers: {_developer.id: _developer},
      ),
    );
    final gate = catalog.pause('traits');
    final service = payroll();
    final pending = service.tick();
    await gate.entered.future;
    await FireDeveloperUseCase(session, catalog).execute(_developer.id);
    gate.release.complete();
    expect((await pending).expense, 0);
    expect(session.currentState.hiredDeveloperIds, isEmpty);
    expect(session.currentState.money, 880);
    service.dispose();
  });

  test('급여 계산 중 상환한 체불을 다시 기록하지 않는다', () async {
    session.save(
      GameSessionState(
        money: 1000,
        hiredDevelopers: {_developer.id: _developer},
        payrollDebts: {
          _developer.id: const PayrollDebtState(unpaidAmount: 100),
        },
      ),
    );
    final gate = catalog.pause('traits');
    final service = payroll();
    final pending = service.tick();
    await gate.entered.future;
    await repayPayrollDebt().execute(_developer.id);
    gate.release.complete();
    await pending;
    expect(session.currentState.payrollDebts, isEmpty);
    expect(session.currentState.money, 898);
    service.dispose();
  });

  test('체불 상환 계산 중 들어온 수익을 보존한다', () async {
    session.save(
      GameSessionState(
        money: 50,
        hiredDevelopers: {_developer.id: _developer},
        payrollDebts: {
          _developer.id: const PayrollDebtState(unpaidAmount: 100),
        },
      ),
    );
    final gate = catalog.pause('traits');
    final pending = repayPayrollDebt().execute(_developer.id);
    await gate.entered.future;
    session.save(session.currentState.copyWith(money: 150));
    gate.release.complete();

    final result = await pending;

    expect(result.paidAmount, 100);
    expect(session.currentState.money, 50);
    expect(session.currentState.payrollDebts, isEmpty);
  });

  test('복지 중단 뒤 급여 계산 중 충돌하면 비용과 알림 모두 재계산한다', () async {
    session.save(
      GameSessionState(
        money: 0,
        hiredDevelopers: {_developer.id: _developer},
        ownedWelfareItemIds: {_welfare.id},
        activeWelfareItemIds: {_welfare.id},
        welfareScore: 10,
      ),
    );
    final gate = catalog.pause('traits', occurrence: 2);
    final pay = payroll();
    final welfare = WelfareExpenseService(session, catalog);
    final economy = EconomyExpenseSettlementService(pay, welfare);
    final notices = <WelfareExpenseNotification>[];
    final subscription = welfare.notifications.listen(notices.add);
    final pending = economy.settle(const Duration(seconds: 1));
    await gate.entered.future;
    expect(session.currentState.activeWelfareItemIds, {_welfare.id});
    session.save(session.currentState.copyWith(money: 100));
    gate.release.complete();
    await pending;
    await Future<void>.delayed(Duration.zero);
    expect(session.currentState.money, 95);
    expect(session.currentState.activeWelfareItemIds, {_welfare.id});
    expect(notices, isEmpty);
    await subscription.cancel();
    economy.dispose();
    pay.dispose();
    welfare.dispose();
  });

  test('자동 생산은 진행도와 완료 보상과 운영 수익을 한 번에 반영한다', () async {
    session.save(
      GameSessionState(
        money: 1000,
        hiredDevelopers: {_developer.id: _developer},
        activeProjectId: _outsource.id,
        runningProductCounts: {_product.id: 1},
      ),
    );
    final gate = catalog.pause('projectById');
    final service = AutoCodeProductionService(
      session,
      WriteCodeUseCase(catalog, session),
      productionFlowCalculator: ProductionFlowCalculator(
        catalog,
        catalog,
        catalog,
        catalog,
        catalog,
        const NoDeveloperTraitEffectCalculator(),
      ),
    );
    final states = <GameSessionState>[];
    final subscription = session.stateChanges.listen(states.add);
    final pending = service.tick();
    await gate.entered.future;
    expect(session.currentState.activeProjectId, _outsource.id);
    expect(session.currentState.money, 1000);
    expect((await service.tick()).producedCode, 0);
    session.save(session.currentState.copyWith(money: 1500));
    gate.release.complete();
    expect((await pending).completedProject, isTrue);
    expect(session.currentState.money, 1608);
    expect(session.currentState.outsourceCompletionCount(_outsource.id), 1);
    expect(states, hasLength(2));
    await subscription.cancel();
    service.dispose();
  });

  test('생산 중 서비스 종료 시 진행도와 수익을 남기지 않는다', () async {
    session.save(
      GameSessionState(
        money: 1000,
        hiredDevelopers: {_developer.id: _developer},
        activeProjectId: _outsource.id,
      ),
    );
    final gate = catalog.pause('projectById');
    final service = AutoCodeProductionService(
      session,
      WriteCodeUseCase(catalog, session),
      productionFlowCalculator: ProductionFlowCalculator(
        catalog,
        catalog,
        catalog,
        catalog,
        catalog,
        const NoDeveloperTraitEffectCalculator(),
      ),
    );
    final pending = service.tick();
    await gate.entered.future;
    service.dispose();
    gate.release.complete();
    expect((await pending).completedProject, isFalse);
    expect(session.currentState.money, 1000);
    expect(session.currentState.activeProjectId, _outsource.id);
  });

  test('동시 복지 구매와 장비 구매는 잔액을 공유하며 중복 차감하지 않는다', () async {
    final welfare = PurchaseWelfareUseCase(
      catalog,
      session,
      UnlockConditionEvaluator(catalog),
    );
    final equipment = PurchaseEquipmentUseCase(
      catalog,
      session,
      UnlockConditionEvaluator(catalog),
    );
    final results = await Future.wait<Object>([
      welfare.execute(_welfare.id),
      welfare.execute(_welfare.id),
      equipment.execute(_equipment.id),
    ]);
    expect(
      results.whereType<PurchaseWelfareResult>().where((r) => r.isPurchased),
      hasLength(1),
    );
    expect(session.currentState.money, 800);
    expect(session.currentState.ownedWelfareItemIds, {_welfare.id});
    expect(session.currentState.ownedEquipmentItemIds, {_equipment.id});
    final upgrade = UpgradeEquipmentUseCase(catalog, session);
    await Future.wait([
      upgrade.execute(_equipment.id),
      upgrade.execute(_equipment.id),
    ]);
    expect(session.currentState.equipmentLevels[_equipment.id], 3);
    expect(session.currentState.money, 650);
  });

  test('복지 활성화 계산 중 발생한 수익을 보존한다', () async {
    session.save(
      GameSessionState(money: 1000, ownedWelfareItemIds: {_welfare.id}),
    );
    final gate = catalog.pause('welfare');
    final pending = ActivateWelfareUseCase(
      catalog,
      session,
    ).execute(_welfare.id);
    await gate.entered.future;
    session.save(session.currentState.copyWith(money: 1500));
    gate.release.complete();
    expect((await pending).isActivated, isTrue);
    expect(session.currentState.money, 1500);
    expect(session.currentState.welfareScore, 10);
  });

  test('프로젝트 팀 확인 중 해고되면 시작을 거부한다', () async {
    session.save(
      GameSessionState(money: 1000, hiredDeveloperIds: {_developer.id}),
    );
    final gate = catalog.pause('developerById');
    final pending = StartProjectUseCase(
      catalog,
      catalog,
      session,
    ).execute(_product.id);
    await gate.entered.future;
    await FireDeveloperUseCase(session, catalog).execute(_developer.id);
    gate.release.complete();
    expect((await pending).status, StartProjectStatus.requiresDevelopers);
    expect(session.currentState.activeProjectId, isNull);
  });

  test('동시 후보 생성은 세대를 잃거나 같은 ID를 별도로 재발급하지 않는다', () async {
    final generator = GenerateDeveloperCandidatesUseCase(
      catalog,
      catalog,
      session,
      nextRandomInt: (_) => 0,
    );
    await Future.wait([
      generator.execute(forceRefresh: true),
      generator.execute(forceRefresh: true),
    ]);
    expect(session.currentState.developerCandidateGeneration, 2);
    expect(
      session.currentState.developerCandidates.every(
        (d) => d.id.startsWith('candidate_1_'),
      ),
      isTrue,
    );
  });

  test('이벤트 조회 중 수락 대상을 닫았다면 다시 수락하지 않는다', () async {
    final now = DateTime.utc(2026);
    session.save(
      GameSessionState(
        money: 1000,
        pendingActiveEvent: PendingActiveEvent(
          definitionId: _event.id,
          createdAt: now,
          expiresAt: now.add(const Duration(seconds: 20)),
        ),
      ),
    );
    final gate = catalog.pause('eventById');
    final pending = AcceptActiveEventUseCase(
      session,
      catalog,
      now: () => now,
    ).execute();
    await gate.entered.future;
    DismissActiveEventUseCase(session).execute();
    gate.release.complete();
    expect((await pending).status, AcceptActiveEventStatus.noPendingEvent);
    expect(session.currentState.activeEvents, isEmpty);
  });

  test('이벤트 발생 중 들어온 돈과 직접 클릭 기록을 보존한다', () async {
    final gate = catalog.pause('events');
    final service = ActiveEventSpawnService(
      session,
      catalog,
      baseChancePercent: 100,
      activeChancePercent: 100,
    );
    final pending = service.tick();
    await gate.entered.future;
    session.save(session.currentState.copyWith(money: 1500));
    RecordActivePlayUseCase(session).recordClick();
    gate.release.complete();
    expect((await pending).status, ActiveEventSpawnStatus.spawned);
    expect(session.currentState.money, 1500);
    expect(session.currentState.activePlayStats.recentClickTimes, hasLength(1));
    service.dispose();
  });

  test('계산 오류나 계속되는 충돌은 중간 결과를 저장하지 않는다', () async {
    await expectLater(
      session.transact<void>((draft) {
        draft.save(draft.currentState.copyWith(money: 0));
        throw StateError('calculation failed');
      }),
      throwsStateError,
    );
    expect(session.currentState.money, 1000);
    await expectLater(
      session.transact<void>((draft) {
        draft.save(draft.currentState.copyWith(money: 0));
        session.save(
          session.currentState.copyWith(money: session.currentState.money + 1),
        );
      }),
      throwsA(isA<GameSessionConflictException>()),
    );
    expect(session.currentState.money, 1032);
  });
}

final _developer = Developer(
  id: 'dev',
  name: '김민준',
  grade: DeveloperGrade.d,
  parts: {DeveloperPart.web},
  codePerSecond: 10,
  salary: 120,
  stress: 0,
  hireCost: 100,
  traitIds: ['plain'],
);
final _otherDeveloper = Developer(
  id: 'other',
  name: '이서준',
  grade: DeveloperGrade.d,
  parts: {DeveloperPart.web},
  codePerSecond: 10,
  salary: 120,
  stress: 0,
  hireCost: 100,
  traitIds: ['plain'],
);
final _welfare = WelfareItem(
  id: 'coffee',
  name: '커피 머신',
  description: '',
  purchaseCost: 100,
  welfareScore: 10,
  upkeepCostPerSecond: 3,
);
final _equipment = EquipmentItem(
  id: 'pc',
  name: 'PC',
  description: '',
  purchaseCost: 100,
  baseUpgradeCost: 50,
  maxLevel: 3,
);
final _outsource = OutsourceProject(
  id: 'out',
  name: '외주',
  description: '',
  grade: ProjectGrade.d,
  requiredCode: 5,
  difficulty: ProjectDifficulty.beginner,
  rewardMoney: 100,
);
final _product = ProductProject(
  id: 'product',
  name: '개발',
  description: '',
  grade: ProjectGrade.d,
  requiredCode: 10,
  incomePerSecond: 8,
  maintenanceCodePerSecond: 2,
  requiredParts: {DeveloperPart.web: 1},
);
const _event = ActiveEventDefinition(
  id: 'event',
  name: '이벤트',
  description: '',
  trigger: ActiveEventTrigger.always,
  acceptLimit: Duration(seconds: 20),
  duration: Duration(seconds: 30),
  weight: 1,
  effects: [],
);

class _Gate {
  _Gate(this.key, this.remaining);
  final String key;
  int remaining;
  final entered = Completer<void>();
  final release = Completer<void>();
}

class _Catalog
    implements
        DeveloperRepository,
        DeveloperTraitRepository,
        ProjectRepository,
        WelfareRepository,
        EquipmentRepository,
        ActiveEventRepository {
  _Gate? _gate;
  _Gate pause(String key, {int occurrence = 1}) =>
      _gate = _Gate(key, occurrence);
  Future<void> _read(String key) async {
    final gate = _gate;
    if (gate == null || gate.key != key || --gate.remaining > 0) return;
    _gate = null;
    gate.entered.complete();
    await gate.release.future;
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async {
    await _read('developers');
    return [_developer, _otherDeveloper];
  }

  @override
  Future<Developer?> getDeveloperById(String id) async {
    await _read('developerById');
    return [_developer, _otherDeveloper].where((d) => d.id == id).firstOrNull;
  }

  @override
  Future<List<DeveloperTrait>> getTraits({bool forceRefresh = false}) async {
    await _read('traits');
    return [];
  }

  @override
  Future<DeveloperTrait?> getTraitById(String id) async => null;
  @override
  Future<List<Project>> getProjects({bool forceRefresh = false}) async {
    await _read('projects');
    return [_outsource, _product];
  }

  @override
  Future<Project?> getProjectById(String id) async {
    await _read('projectById');
    return [_outsource, _product].where((p) => p.id == id).firstOrNull;
  }

  @override
  Future<List<ProductProject>> getProductProjects() async => [_product];
  @override
  Future<List<OutsourceProject>> getOutsourceProjects() async => [_outsource];
  @override
  Future<List<WelfareItem>> getWelfareItems({bool forceRefresh = false}) async {
    await _read('welfare');
    return [_welfare];
  }

  @override
  Future<WelfareItem?> getWelfareItemById(String id) async =>
      id == _welfare.id ? _welfare : null;
  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async => [_equipment];
  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async =>
      id == _equipment.id ? _equipment : null;
  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async {
    await _read('events');
    return [_event];
  }

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    await _read('eventById');
    return id == _event.id ? _event : null;
  }
}
