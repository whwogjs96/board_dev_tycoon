import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/equipment_item.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/repositories/equipment_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/services/unlock_condition_evaluator.dart';
import 'package:board_dev_tycoon/domain/use_cases/equipment_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EquipmentUseCases', () {
    test('장비를 구매하면 돈을 차감하고 1레벨로 보유한다', () async {
      final context = _TestContext(money: 1000);

      final result = await context.purchase.execute('developer_pc');

      expect(result.status, PurchaseEquipmentStatus.purchased);
      expect(context.session.currentState.money, 500);
      expect(context.session.currentState.ownedEquipmentItemIds, {
        'developer_pc',
      });
      expect(context.session.currentState.equipmentLevels['developer_pc'], 1);

      context.dispose();
    });

    test('보유 장비를 활성화하고 비활성화한다', () async {
      final context = _TestContext(money: 1000);
      await context.purchase.execute('developer_pc');

      final activated = await context.activate.execute('developer_pc');
      final deactivated = await context.deactivate.execute('developer_pc');

      expect(activated.status, ActivateEquipmentStatus.activated);
      expect(deactivated.status, DeactivateEquipmentStatus.deactivated);
      expect(context.session.currentState.activeEquipmentItemIds, isEmpty);

      context.dispose();
    });

    test('장비를 업그레이드하면 레벨별 비용을 차감한다', () async {
      final context = _TestContext(money: 1000);
      await context.purchase.execute('developer_pc');

      final result = await context.upgrade.execute('developer_pc');

      expect(result.status, UpgradeEquipmentStatus.upgraded);
      expect(context.session.currentState.money, 300);
      expect(context.session.currentState.equipmentLevels['developer_pc'], 2);

      context.dispose();
    });

    test('해금 조건을 만족하지 못한 장비는 구매하지 않는다', () async {
      final context = _TestContext(money: 5000);

      final result = await context.purchase.execute('test_device_set');

      expect(result.status, PurchaseEquipmentStatus.locked);
      expect(result.unmetConditionLabels, ['D등급 프로젝트 3회 완료']);
      expect(context.session.currentState.money, 5000);
      expect(context.session.currentState.ownedEquipmentItemIds, isEmpty);

      context.dispose();
    });

    test('해금 조건을 만족한 장비는 구매할 수 있다', () async {
      final context = _TestContext(
        money: 5000,
        initialState: GameSessionState(
          money: 5000,
          outsourceCompletionCounts: const {'landing_page': 3},
        ),
      );

      final result = await context.purchase.execute('test_device_set');

      expect(result.status, PurchaseEquipmentStatus.purchased);
      expect(context.session.currentState.money, 3000);
      expect(context.session.currentState.ownedEquipmentItemIds, {
        'test_device_set',
      });

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({required int money, GameSessionState? initialState}) {
    session = InMemoryGameSessionRepository(
      initialState: initialState ?? GameSessionState(money: money),
    );
    repository = _FakeEquipmentRepository(_items);
    purchase = PurchaseEquipmentUseCase(
      repository,
      session,
      UnlockConditionEvaluator(_FakeProjectRepository(_projects)),
    );
    activate = ActivateEquipmentUseCase(repository, session);
    deactivate = DeactivateEquipmentUseCase(repository, session);
    upgrade = UpgradeEquipmentUseCase(repository, session);
  }

  late final InMemoryGameSessionRepository session;
  late final EquipmentRepository repository;
  late final PurchaseEquipmentUseCase purchase;
  late final ActivateEquipmentUseCase activate;
  late final DeactivateEquipmentUseCase deactivate;
  late final UpgradeEquipmentUseCase upgrade;

  void dispose() {
    session.dispose();
  }
}

final _items = <EquipmentItem>[
  EquipmentItem(
    id: 'developer_pc',
    name: '개발용 PC',
    description: '',
    purchaseCost: 500,
    baseUpgradeCost: 200,
    maxLevel: 3,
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
