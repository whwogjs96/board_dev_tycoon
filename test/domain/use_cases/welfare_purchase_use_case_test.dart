import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/unlock_condition_evaluator.dart';
import 'package:board_dev_tycoon/domain/use_cases/welfare_purchase_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PurchaseWelfareUseCase', () {
    test('돈이 충분하면 구매 비용을 차감하고 복지를 소유 목록에 추가한다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.purchased);
      expect(result.item?.id, 'coffee_machine');
      expect(context.session.currentState.money, 500);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'coffee_machine',
      });
      expect(context.session.currentState.activeWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('복지 아이템 스냅샷을 직접 구매한다', () async {
      final item = WelfareItem(
        id: 'monitor_upgrade',
        name: '모니터 업그레이드',
        description: '작업 환경 개선',
        purchaseCost: 800,
        welfareScore: 8,
        upkeepCostPerSecond: 2,
      );
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = await context.purchaseWelfare.executeItem(item);

      expect(result.status, PurchaseWelfareStatus.purchased);
      expect(context.session.currentState.money, 200);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'monitor_upgrade',
      });

      context.dispose();
    });

    test('존재하지 않는 복지는 구매하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 1000));

      final result = await context.purchaseWelfare.execute('unknown');

      expect(result.status, PurchaseWelfareStatus.notFound);
      expect(context.session.currentState.money, 1000);
      expect(context.session.currentState.ownedWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('이미 구매한 복지는 중복 구매하지 않는다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 1000,
          ownedWelfareItemIds: const {'coffee_machine'},
        ),
      );

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.alreadyOwned);
      expect(context.session.currentState.money, 1000);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'coffee_machine',
      });

      context.dispose();
    });

    test('구매 비용이 부족하면 구매하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 499));

      final result = await context.purchaseWelfare.execute('coffee_machine');

      expect(result.status, PurchaseWelfareStatus.notEnoughMoney);
      expect(context.session.currentState.money, 499);
      expect(context.session.currentState.ownedWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('해금 조건을 만족하지 못하면 구매하지 않는다', () async {
      final context = _TestContext(initialState: GameSessionState(money: 5000));

      final result = await context.purchaseWelfare.execute('office_chair');

      expect(result.status, PurchaseWelfareStatus.locked);
      expect(result.unmetConditionLabels, ['D등급 프로젝트 3회 완료']);
      expect(context.session.currentState.money, 5000);
      expect(context.session.currentState.ownedWelfareItemIds, isEmpty);

      context.dispose();
    });

    test('해금 조건을 만족하면 구매할 수 있다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          money: 5000,
          outsourceCompletionCounts: const {'landing_page': 3},
        ),
      );

      final result = await context.purchaseWelfare.execute('office_chair');

      expect(result.status, PurchaseWelfareStatus.purchased);
      expect(context.session.currentState.money, 3200);
      expect(context.session.currentState.ownedWelfareItemIds, {
        'office_chair',
      });

      context.dispose();
    });
  });
}

final class _TestContext {
  _TestContext({GameSessionState? initialState}) {
    welfareRepository = _FakeWelfareRepository(_welfareItems);
    final projectRepository = _FakeProjectRepository(_projects);
    session = InMemoryGameSessionRepository(initialState: initialState);
    purchaseWelfare = PurchaseWelfareUseCase(
      welfareRepository,
      session,
      UnlockConditionEvaluator(projectRepository),
    );
  }

  late final WelfareRepository welfareRepository;
  late final InMemoryGameSessionRepository session;
  late final PurchaseWelfareUseCase purchaseWelfare;

  void dispose() => session.dispose();
}

final _welfareItems = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '기본 복지',
    purchaseCost: 500,
    welfareScore: 5,
    upkeepCostPerSecond: 1,
  ),
  WelfareItem(
    id: 'office_chair',
    name: '고급 사무용 의자',
    description: '피로 감소',
    purchaseCost: 1800,
    welfareScore: 12,
    upkeepCostPerSecond: 3,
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
  Future<List<WelfareItem>> getWelfareItems({
    bool forceRefresh = false,
  }) async => items;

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
