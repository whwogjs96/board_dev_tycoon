import 'dart:async';

import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/unlock_condition_evaluator.dart';
import 'package:board_dev_tycoon/domain/use_cases/equipment_use_cases.dart';
import 'package:board_dev_tycoon/domain/use_cases/incentive_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_activation_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_purchase_use_case.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_shutdown_priority_use_case.dart';
import 'package:board_dev_tycoon/ui/company/company_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CompanyViewModel', () {
    test('해금 조건을 만족하지 못한 복지는 잠긴 상태로 표시한다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 5000));

      await context.viewModel.loadCompany();

      final item = context.viewModel.state.welfareItems.firstWhere(
        (item) => item.id == 'office_chair',
      );
      expect(item.isUnlocked, isFalse);
      expect(item.canPurchase, isFalse);
      expect(item.unlockConditionLabels, ['D등급 프로젝트 3회 완료']);

      context.dispose();
    });

    test('해금 조건을 만족한 복지는 구매 가능 상태로 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 5000,
          outsourceCompletionCounts: const {'landing_page': 3},
        ),
      );

      await context.viewModel.loadCompany();

      final item = context.viewModel.state.welfareItems.firstWhere(
        (item) => item.id == 'office_chair',
      );
      expect(item.isUnlocked, isTrue);
      expect(item.canPurchase, isTrue);
      expect(item.unlockConditionLabels, isEmpty);

      context.dispose();
    });

    test('해금 조건을 만족하지 못한 장비는 잠긴 상태로 표시한다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 5000));

      await context.viewModel.loadCompany();

      final item = context.viewModel.state.equipmentItems.firstWhere(
        (item) => item.id == 'test_device_set',
      );
      expect(item.isUnlocked, isFalse);
      expect(item.canPurchase, isFalse);
      expect(item.unlockConditionLabels, ['D등급 프로젝트 3회 완료']);

      context.dispose();
    });

    test('해금 조건을 만족한 장비는 구매 가능 상태로 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 5000,
          outsourceCompletionCounts: const {'landing_page': 3},
        ),
      );

      await context.viewModel.loadCompany();

      final item = context.viewModel.state.equipmentItems.firstWhere(
        (item) => item.id == 'test_device_set',
      );
      expect(item.isUnlocked, isTrue);
      expect(item.canPurchase, isTrue);
      expect(item.unlockConditionLabels, isEmpty);

      context.dispose();
    });

    test('인센티브를 화면 상태로 노출하고 지급할 수 있다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 2000));

      await context.viewModel.loadCompany();
      final before = context.viewModel.state.incentiveItems
          .where((item) => item.id == 'sprint_bonus')
          .single;
      expect(before.canGrant, isTrue);
      expect(before.isActive, isFalse);

      final result = context.viewModel.grantIncentive('sprint_bonus');
      await Future<void>.delayed(Duration.zero);

      expect(result.isGranted, isTrue);
      final after = context.viewModel.state.incentiveItems
          .where((item) => item.id == 'sprint_bonus')
          .single;
      expect(after.isActive, isTrue);
      expect(after.remainingTimeLabel, '45초');
      expect(context.session.currentState.money, 500);

      context.dispose();
    });

    test('활성 복지와 장비 효과를 합산해 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2000,
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'coffee_machine'},
          ownedEquipmentItemIds: const {'developer_pc'},
          activeEquipmentItemIds: const {'developer_pc'},
          equipmentLevels: const {'developer_pc': 2},
        ),
      );

      await context.viewModel.loadCompany();

      final state = context.viewModel.state;
      expect(
        state.activeEffectSummaryLabels,
        containsAll(['개발자 코드 +5%', '클릭 코드 +6%']),
      );
      expect(state.equipmentSummaryEffectLabels, ['클릭 코드 +6%']);

      final welfare = state.welfareItems.singleWhere(
        (item) => item.id == 'coffee_machine',
      );
      expect(
        welfare.activeEffectLabels,
        containsAll(['복지 +5', '유지비 -1/s', '개발자 코드 +5%']),
      );

      final equipment = state.equipmentItems.singleWhere(
        (item) => item.id == 'developer_pc',
      );
      expect(equipment.currentEffectLabels, ['클릭 코드 +6%']);
      expect(equipment.nextLevelEffectLabels, ['클릭 코드 +9%']);

      context.dispose();
    });

    test('비활성 장비는 활성화 시 적용될 효과를 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2000,
          ownedEquipmentItemIds: const {'developer_pc'},
          equipmentLevels: const {'developer_pc': 1},
        ),
      );

      await context.viewModel.loadCompany();

      final equipment = context.viewModel.state.equipmentItems.singleWhere(
        (item) => item.id == 'developer_pc',
      );
      expect(equipment.currentEffectLabels, isEmpty);
      expect(equipment.activationDeltaLabels, ['클릭 코드 +3%']);
      expect(equipment.nextLevelEffectLabels, ['클릭 코드 +6%']);

      context.dispose();
    });

    test('복지 활성화 후 순수익이 음수이면 적자 전환으로 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2000,
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      await context.viewModel.loadCompany();

      final welfare = context.viewModel.state.welfareItems.singleWhere(
        (item) => item.id == 'coffee_machine',
      );
      expect(welfare.activationNetIncome, -1);
      expect(welfare.activationNetIncomeLabel, '-1/s');
      expect(welfare.activationMakesDeficit, isTrue);

      context.dispose();
    });

    test('복지 활성화 예상 순수익에 평균 초당 인건비를 표시한다', () async {
      final developer = Developer(
        id: 'fractional_dev',
        name: '최윤서',
        grade: DeveloperGrade.d,
        parts: const {DeveloperPart.web},
        codePerSecond: 5,
        salary: 100,
        stress: 0,
        hireCost: 300,
      );
      final context = _TestContext(
        initialState: GameSessionState(
          money: 2000,
          hiredDevelopers: {developer.id: developer},
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      await context.viewModel.loadCompany();

      final welfare = context.viewModel.state.welfareItems.singleWhere(
        (item) => item.id == 'coffee_machine',
      );
      expect(context.viewModel.state.currentNetIncomeLabel, '-1.7/s');
      expect(welfare.activationNetIncomeLabel, '-2.7/s');
      expect(welfare.activationMakesDeficit, isTrue);

      context.dispose();
    });

    test('느리게 완료된 이전 세션 갱신이 최신 화면을 덮어쓰지 않는다', () async {
      final developerRepository = _ControlledDeveloperRepository();
      final context = _TestContext(
        initialState: GameSessionState(),
        developerRepository: developerRepository,
      );

      await context.viewModel.loadCompany();

      context.session.save(
        GameSessionState(hiredDeveloperIds: const {'delayed_developer'}),
      );
      await _waitUntil(() => developerRepository.requestCount == 1);

      context.session.save(GameSessionState());
      await _settleAsync();
      expect(context.viewModel.state.currentNetIncomeLabel, '+0/s');

      developerRepository.completeRequest(0, _delayedDeveloper);
      await _waitUntil(() => developerRepository.requestCount == 2);
      developerRepository.completeRequest(1, _delayedDeveloper);
      await _settleAsync();

      expect(context.viewModel.state.currentNetIncomeLabel, '+0/s');

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    DeveloperRepository? developerRepository,
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final welfareRepository = _FakeWelfareRepository(_welfareItems);
    final equipmentRepository = _FakeEquipmentRepository(_equipmentItems);
    final resolvedDeveloperRepository =
        developerRepository ?? const _FakeDeveloperRepository();
    final projectRepository = _FakeProjectRepository(_projects);
    final unlockConditionEvaluator = UnlockConditionEvaluator(
      projectRepository,
    );
    viewModel = CompanyViewModel(
      welfareRepository,
      equipmentRepository,
      resolvedDeveloperRepository,
      projectRepository,
      unlockConditionEvaluator,
      session,
      PurchaseWelfareUseCase(
        welfareRepository,
        session,
        unlockConditionEvaluator,
      ),
      ActivateWelfareUseCase(welfareRepository, session),
      DeactivateWelfareUseCase(welfareRepository, session),
      SetWelfareShutdownPriorityUseCase(session),
      PurchaseEquipmentUseCase(
        equipmentRepository,
        session,
        unlockConditionEvaluator,
      ),
      ActivateEquipmentUseCase(equipmentRepository, session),
      DeactivateEquipmentUseCase(equipmentRepository, session),
      UpgradeEquipmentUseCase(equipmentRepository, session),
      GrantIncentiveUseCase(session),
    );
  }

  late final InMemoryGameSessionRepository session;
  late final CompanyViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}

final class _ControlledDeveloperRepository implements DeveloperRepository {
  final List<Completer<Developer?>> _requests = [];

  int get requestCount => _requests.length;

  void completeRequest(int index, Developer? developer) {
    _requests[index].complete(developer);
  }

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      const [];

  @override
  Future<Developer?> getDeveloperById(String id) {
    final completer = Completer<Developer?>();
    _requests.add(completer);
    return completer.future;
  }
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100 && !condition(); attempt++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(condition(), isTrue);
}

Future<void> _settleAsync() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final _delayedDeveloper = Developer(
  id: 'delayed_developer',
  name: '김지훈',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 1,
  salary: 120,
  stress: 0,
  hireCost: 300,
);

final _welfareItems = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '',
    purchaseCost: 500,
    welfareScore: 5,
    upkeepCostPerSecond: 1,
    effects: [
      WelfareEffect(type: WelfareEffectType.developerCodePercent, value: 5),
    ],
  ),
  WelfareItem(
    id: 'office_chair',
    name: '고급 사무용 의자',
    description: '',
    purchaseCost: 1800,
    welfareScore: 12,
    upkeepCostPerSecond: 3,
    unlockConditionIds: const ['complete_d_projects_3'],
  ),
];

final _equipmentItems = <EquipmentItem>[
  EquipmentItem(
    id: 'developer_pc',
    name: '개발용 PC',
    description: '',
    purchaseCost: 500,
    baseUpgradeCost: 200,
    maxLevel: 3,
    effects: [
      WelfareEffect(type: WelfareEffectType.clickCodePercent, value: 3),
    ],
  ),
  EquipmentItem(
    id: 'test_device_set',
    name: '테스트 기기 세트',
    description: '',
    purchaseCost: 2000,
    baseUpgradeCost: 900,
    maxLevel: 3,
    unlockConditionIds: const ['complete_d_projects_3'],
  ),
];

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

final class _FakeDeveloperRepository implements DeveloperRepository {
  const _FakeDeveloperRepository();

  @override
  Future<Developer?> getDeveloperById(String id) async => null;

  @override
  Future<List<Developer>> getDevelopers({bool forceRefresh = false}) async =>
      const [];
}

final class _FakeEquipmentRepository implements EquipmentRepository {
  const _FakeEquipmentRepository(this.items);

  final List<EquipmentItem> items;

  @override
  Future<List<EquipmentItem>> getEquipmentItems({
    bool forceRefresh = false,
  }) async {
    return items;
  }

  @override
  Future<EquipmentItem?> getEquipmentItemById(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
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
