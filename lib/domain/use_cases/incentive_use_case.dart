import '../models/active_incentive.dart';
import '../models/incentive_item.dart';
import '../repositories/game_session_repository.dart';

enum GrantIncentiveStatus { granted, notFound, notEnoughMoney }

class GrantIncentiveResult {
  const GrantIncentiveResult(this.status, {this.item});

  final GrantIncentiveStatus status;
  final IncentiveItem? item;

  bool get isGranted => status == GrantIncentiveStatus.granted;
}

class GrantIncentiveUseCase {
  const GrantIncentiveUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  List<IncentiveItem> get items => incentiveItems;

  GrantIncentiveResult execute(String incentiveId) =>
      _gameSessionRepository.transactSync((session) {
        final item = incentiveItemById(incentiveId);
        if (item == null) {
          return const GrantIncentiveResult(GrantIncentiveStatus.notFound);
        }

        final state = session.currentState;
        if (state.money < item.cost) {
          return GrantIncentiveResult(
            GrantIncentiveStatus.notEnoughMoney,
            item: item,
          );
        }

        session.save(
          state.copyWith(
            money: state.money - item.cost,
            activeIncentives: {
              incentiveId: ActiveIncentive(
                id: incentiveId,
                remainingSeconds: item.durationSeconds,
              ),
            },
          ),
        );
        return GrantIncentiveResult(GrantIncentiveStatus.granted, item: item);
      });
}

IncentiveItem? incentiveItemById(String id) {
  for (final item in incentiveItems) {
    if (item.id == id) {
      return item;
    }
  }
  return null;
}

const incentiveItems = <IncentiveItem>[
  IncentiveItem(
    id: 'focus_time',
    name: '집중 코딩 타임',
    description: '짧은 시간 동안 개발자들의 코드 생산량을 끌어올립니다.',
    cost: 500,
    durationSeconds: 30,
    developerCodePercent: 25,
  ),
  IncentiveItem(
    id: 'sprint_bonus',
    name: '스프린트 보너스',
    description: '마감 직전 프로젝트를 밀어붙이기 좋은 중간 규모 인센티브입니다.',
    cost: 1500,
    durationSeconds: 45,
    developerCodePercent: 50,
  ),
  IncentiveItem(
    id: 'release_push',
    name: '출시 전쟁 모드',
    description: '큰 비용을 들여 팀 전체 생산량을 크게 올립니다.',
    cost: 5000,
    durationSeconds: 60,
    developerCodePercent: 100,
  ),
];
