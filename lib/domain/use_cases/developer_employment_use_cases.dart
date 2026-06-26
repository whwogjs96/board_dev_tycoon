import '../models/developer.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';

enum HireDeveloperStatus {
  hired,
  notFound,
  alreadyHired,
  notEnoughMoney,
  insufficientWelfare,
}

class HireDeveloperResult {
  const HireDeveloperResult(this.status, {this.developer});

  final HireDeveloperStatus status;
  final Developer? developer;

  bool get isHired => status == HireDeveloperStatus.hired;
}

class HireDeveloperUseCase {
  const HireDeveloperUseCase(
    this._developerRepository,
    this._gameSessionRepository,
  );

  final DeveloperRepository _developerRepository;
  final GameSessionRepository _gameSessionRepository;

  Future<HireDeveloperResult> execute(String developerId) async {
    final developer = await _developerRepository.getDeveloperById(developerId);
    if (developer == null) {
      return const HireDeveloperResult(HireDeveloperStatus.notFound);
    }

    final state = _gameSessionRepository.currentState;
    if (state.isDeveloperHired(developer.id)) {
      return HireDeveloperResult(
        HireDeveloperStatus.alreadyHired,
        developer: developer,
      );
    }
    if (state.money < developer.hireCost) {
      return HireDeveloperResult(
        HireDeveloperStatus.notEnoughMoney,
        developer: developer,
      );
    }
    if (state.welfareScore < developer.stress) {
      return HireDeveloperResult(
        HireDeveloperStatus.insufficientWelfare,
        developer: developer,
      );
    }

    _gameSessionRepository.save(
      state.copyWith(
        money: state.money - developer.hireCost,
        hiredDeveloperIds: {...state.hiredDeveloperIds, developer.id},
      ),
    );

    return HireDeveloperResult(HireDeveloperStatus.hired, developer: developer);
  }
}

enum FireDeveloperStatus { fired, notHired }

class FireDeveloperResult {
  const FireDeveloperResult(this.status, {this.developerId});

  final FireDeveloperStatus status;
  final String? developerId;

  bool get isFired => status == FireDeveloperStatus.fired;
}

class FireDeveloperUseCase {
  const FireDeveloperUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  FireDeveloperResult execute(String developerId) {
    final state = _gameSessionRepository.currentState;
    if (!state.isDeveloperHired(developerId)) {
      return const FireDeveloperResult(FireDeveloperStatus.notHired);
    }

    _gameSessionRepository.save(
      state.copyWith(
        hiredDeveloperIds: {...state.hiredDeveloperIds}..remove(developerId),
      ),
    );

    return FireDeveloperResult(
      FireDeveloperStatus.fired,
      developerId: developerId,
    );
  }
}
