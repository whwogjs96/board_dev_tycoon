import 'package:board_dev_tycoon/data/repositories/in_memory_game_session_repository.dart';
import 'package:board_dev_tycoon/domain/models/active_event.dart';
import 'package:board_dev_tycoon/domain/models/active_event_definition.dart';
import 'package:board_dev_tycoon/domain/models/active_event_effect.dart';
import 'package:board_dev_tycoon/domain/models/developer.dart';
import 'package:board_dev_tycoon/domain/models/developer_grade.dart';
import 'package:board_dev_tycoon/domain/models/developer_part.dart';
import 'package:board_dev_tycoon/domain/models/game_session_state.dart';
import 'package:board_dev_tycoon/domain/models/project.dart';
import 'package:board_dev_tycoon/domain/models/project_difficulty.dart';
import 'package:board_dev_tycoon/domain/models/project_grade.dart';
import 'package:board_dev_tycoon/domain/models/welfare_effect.dart';
import 'package:board_dev_tycoon/domain/models/welfare_item.dart';
import 'package:board_dev_tycoon/domain/repositories/active_event_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/developer_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/project_repository.dart';
import 'package:board_dev_tycoon/domain/repositories/welfare_repository.dart';
import 'package:board_dev_tycoon/domain/services/welfare_effect_calculator.dart';
import 'package:board_dev_tycoon/domain/use_cases/write_code_use_case.dart';
import 'package:board_dev_tycoon/ui/workspace/workspace_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WorkspaceViewModel', () {
    test('게임 상태가 바뀌지 않아도 이벤트 남은 시간을 1초마다 갱신한다', () async {
      final now = DateTime.now().toUtc();
      final context = _TestContext(
        initialState: GameSessionState(
          pendingActiveEvent: PendingActiveEvent(
            definitionId: _quietEvent.id,
            createdAt: now,
            expiresAt: now.add(const Duration(seconds: 20)),
          ),
        ),
      );
      await _pumpAsync();
      final before = context.viewModel.state.pendingEvent?.remainingLabel;

      await Future<void>.delayed(const Duration(milliseconds: 2100));
      await _pumpAsync();

      expect(before, '20s');
      expect(context.viewModel.state.pendingEvent?.remainingLabel, '18s');

      context.dispose();
    });

    test('수락 제한 시간이 지나면 정리 전이라도 이벤트 카드를 숨긴다', () async {
      final now = DateTime.now().toUtc();
      final context = _TestContext(
        initialState: GameSessionState(
          pendingActiveEvent: PendingActiveEvent(
            definitionId: _quietEvent.id,
            createdAt: now.subtract(const Duration(seconds: 19)),
            expiresAt: now.add(const Duration(milliseconds: 800)),
          ),
        ),
      );
      await _pumpAsync();
      expect(context.viewModel.state.pendingEvent?.remainingLabel, '1s');

      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await _pumpAsync();

      expect(context.viewModel.state.pendingEvent, isNull);
      expect(context.session.currentState.pendingActiveEvent, isNotNull);

      context.dispose();
    });

    test('코드 생산 흐름에 생산, 유지, 프로젝트 투입, 수익을 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          runningProductCounts: const {'todo_saas': 1},
          ownedWelfareItemIds: const {'coffee_machine'},
          activeWelfareItemIds: const {'coffee_machine'},
          hiredDevelopers: {
            _webDeveloper.id: _webDeveloper,
            _serverDeveloper.id: _serverDeveloper,
          },
        ),
      );

      await _pumpAsync();

      final flow = context.viewModel.state.codeFlow;
      expect(flow.productionLabel, '12/s');
      expect(flow.maintenanceLabel, '5/5/s');
      expect(flow.projectInputLabel, '7/s');
      expect(flow.incomeLabel, '+25/s');
      expect(flow.payrollExpenseLabel, '-3.8/s');
      expect(flow.welfareExpenseLabel, '-2/s');
      expect(flow.netIncomeLabel, '+19.2/s');
      expect(flow.statusLabel, '안정');
      expect(flow.isStable, isTrue);

      context.dispose();
    });

    test('유지 코드가 부족하면 부족 상태와 감소된 수익을 표시한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(
          activeProjectId: 'landing_page',
          runningProductCounts: const {'bug_tracker': 1},
          hiredDevelopers: {_serverDeveloper.id: _serverDeveloper},
        ),
      );

      await _pumpAsync();

      final flow = context.viewModel.state.codeFlow;
      expect(flow.productionLabel, '5/s');
      expect(flow.maintenanceLabel, '5/10/s');
      expect(flow.projectInputLabel, '0/s');
      expect(flow.incomeLabel, '+20/s');
      expect(flow.payrollExpenseLabel, '-1.8/s');
      expect(flow.welfareExpenseLabel, '-0/s');
      expect(flow.netIncomeLabel, '+18.2/s');
      expect(flow.statusLabel, '부족 5/s');
      expect(flow.isStable, isFalse);

      context.dispose();
    });

    test('클릭 코드 보너스를 수동 입력 코드량에 반영한다', () async {
      final context = _TestContext(
        initialState: GameSessionState(activeProjectId: 'landing_page'),
        welfareEffectCalculator: const _FixedWelfareEffectCalculator({
          WelfareEffectType.clickCodePercent: 50,
        }),
      );

      await _pumpAsync();

      context.viewModel.writeCode();
      context.viewModel.writeCode();
      await _pumpAsync();

      expect(context.session.currentState.progressFor('landing_page'), 3);

      context.dispose();
    });
  });
}

Future<void> _pumpAsync() async {
  for (var index = 0; index < 5; index += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

final class _TestContext {
  _TestContext({
    required GameSessionState initialState,
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
  }) {
    session = InMemoryGameSessionRepository(initialState: initialState);
    final projectRepository = _FakeProjectRepository(_projects);
    viewModel = WorkspaceViewModel(
      projectRepository,
      _FakeDeveloperRepository(_developers),
      _FakeWelfareRepository(_welfareItems),
      session,
      WriteCodeUseCase(projectRepository, session),
      activeEventRepository: const _FakeActiveEventRepository([_quietEvent]),
      welfareEffectCalculator: welfareEffectCalculator,
    );
  }

  late final InMemoryGameSessionRepository session;
  late final WorkspaceViewModel viewModel;

  void dispose() {
    viewModel.dispose();
    session.dispose();
  }
}

final class _FixedWelfareEffectCalculator implements WelfareEffectCalculator {
  const _FixedWelfareEffectCalculator(this.values);

  final Map<WelfareEffectType, int> values;

  @override
  Future<int> totalPercent(WelfareEffectType type) async {
    return values[type] ?? 0;
  }
}

final _developers = <Developer>[_webDeveloper, _serverDeveloper];

final _webDeveloper = Developer(
  id: 'web_dev',
  name: '김도현',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.web},
  codePerSecond: 7,
  salary: 120,
  stress: 0,
  hireCost: 200,
);

final _serverDeveloper = Developer(
  id: 'server_dev',
  name: '이서준',
  grade: DeveloperGrade.d,
  parts: const {DeveloperPart.server},
  codePerSecond: 5,
  salary: 110,
  stress: 0,
  hireCost: 180,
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
  ProductProject(
    id: 'todo_saas',
    name: '할 일 관리 SaaS',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 500,
    incomePerSecond: 25,
    maintenanceCodePerSecond: 5,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
  ProductProject(
    id: 'bug_tracker',
    name: '버그 트래커',
    description: '',
    grade: ProjectGrade.c,
    requiredCode: 600,
    incomePerSecond: 40,
    maintenanceCodePerSecond: 10,
    requiredParts: const {DeveloperPart.web: 1, DeveloperPart.server: 1},
  ),
];

final _welfareItems = <WelfareItem>[
  WelfareItem(
    id: 'coffee_machine',
    name: '커피 머신',
    description: '',
    purchaseCost: 500,
    welfareScore: 5,
    upkeepCostPerSecond: 2,
  ),
];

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

const _quietEvent = ActiveEventDefinition(
  id: 'quiet_morning',
  name: '조용한 오전',
  description: '',
  trigger: ActiveEventTrigger.always,
  acceptLimit: Duration(seconds: 20),
  duration: Duration(seconds: 50),
  weight: 1,
  effects: [
    ActiveEventEffect(
      type: ActiveEventEffectType.developerCodePercent,
      value: 10,
    ),
  ],
);

final class _FakeActiveEventRepository implements ActiveEventRepository {
  const _FakeActiveEventRepository(this.events);

  final List<ActiveEventDefinition> events;

  @override
  Future<List<ActiveEventDefinition>> getActiveEvents({
    bool forceRefresh = false,
  }) async => events;

  @override
  Future<ActiveEventDefinition?> getActiveEventById(String id) async {
    for (final event in events) {
      if (event.id == id) {
        return event;
      }
    }
    return null;
  }
}
