import '../models/developer.dart';
import '../models/welfare_effect.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_session_repository.dart';
import '../services/developer_trait_effect_calculator.dart';
import '../services/welfare_effect_calculator.dart';

enum HireDeveloperStatus {
  hired,
  notFound,
  alreadyHired,
  notEnoughMoney,
  insufficientWelfare,
  officeFull,
}

class HireDeveloperResult {
  const HireDeveloperResult(this.status, {this.developer});

  final HireDeveloperStatus status;
  final Developer? developer;

  bool get isHired => status == HireDeveloperStatus.hired;
}

class HireDeveloperUseCase {
  HireDeveloperUseCase(
    this._developerRepository,
    this._gameSessionRepository, {
    DeveloperTraitEffectCalculator developerTraitEffectCalculator =
        const NoDeveloperTraitEffectCalculator(),
    WelfareEffectCalculator welfareEffectCalculator =
        const NoWelfareEffectCalculator(),
    this.baseHireCapacity = 2,
  }) : _developerTraitEffectCalculator = developerTraitEffectCalculator,
       _welfareEffectCalculator = welfareEffectCalculator {
    if (baseHireCapacity <= 0) {
      throw ArgumentError.value(
        baseHireCapacity,
        'baseHireCapacity',
        '기본 고용 한도는 0보다 커야 합니다.',
      );
    }
  }

  final DeveloperRepository _developerRepository;
  final GameSessionRepository _gameSessionRepository;
  final DeveloperTraitEffectCalculator _developerTraitEffectCalculator;
  final WelfareEffectCalculator _welfareEffectCalculator;
  final int baseHireCapacity;

  Future<HireDeveloperResult> execute(String developerId) async {
    final developer = await _developerRepository.getDeveloperById(developerId);
    if (developer == null) {
      return const HireDeveloperResult(HireDeveloperStatus.notFound);
    }

    return executeDeveloper(developer);
  }

  Future<HireDeveloperResult> executeDeveloper(Developer developer) async {
    final state = _gameSessionRepository.currentState;
    if (state.isDeveloperHired(developer.id)) {
      return HireDeveloperResult(
        HireDeveloperStatus.alreadyHired,
        developer: developer,
      );
    }
    final maxHireCount = await _maxHireCount();
    if (state.hiredDeveloperIds.length >= maxHireCount) {
      return HireDeveloperResult(
        HireDeveloperStatus.officeFull,
        developer: developer,
      );
    }
    if (state.money < developer.hireCost) {
      return HireDeveloperResult(
        HireDeveloperStatus.notEnoughMoney,
        developer: developer,
      );
    }
    final requiredWelfare = await _developerTraitEffectCalculator.stressFor(
      developer,
    );
    if (state.welfareScore < requiredWelfare) {
      return HireDeveloperResult(
        HireDeveloperStatus.insufficientWelfare,
        developer: developer,
      );
    }

    _gameSessionRepository.save(
      state.copyWith(
        money: state.money - developer.hireCost,
        hiredDeveloperIds: {...state.hiredDeveloperIds, developer.id},
        hiredDevelopers: {...state.hiredDevelopers, developer.id: developer},
        developerCandidates: state.developerCandidates
            .where((candidate) => candidate.id != developer.id)
            .toList(growable: false),
      ),
    );

    return HireDeveloperResult(HireDeveloperStatus.hired, developer: developer);
  }

  Future<int> _maxHireCount() async {
    final expansion = await _welfareEffectCalculator.totalPercent(
      WelfareEffectType.hireCapacity,
    );
    return baseHireCapacity + expansion;
  }
}

enum FireDeveloperStatus { fired, notHired, notEnoughMoney }

class FireDeveloperResult {
  const FireDeveloperResult(
    this.status, {
    this.developerId,
    this.severance = 0,
  });

  final FireDeveloperStatus status;
  final String? developerId;
  final int severance;

  bool get isFired => status == FireDeveloperStatus.fired;
}

class FireDeveloperUseCase {
  const FireDeveloperUseCase(this._gameSessionRepository);

  final GameSessionRepository _gameSessionRepository;

  FireDeveloperResult execute(String developerId, {int severance = 0}) {
    final state = _gameSessionRepository.currentState;
    if (!state.isDeveloperHired(developerId)) {
      return const FireDeveloperResult(FireDeveloperStatus.notHired);
    }
    if (state.money < severance) {
      return FireDeveloperResult(
        FireDeveloperStatus.notEnoughMoney,
        developerId: developerId,
        severance: severance,
      );
    }

    _gameSessionRepository.save(
      state.copyWith(
        money: state.money - severance,
        hiredDeveloperIds: {...state.hiredDeveloperIds}..remove(developerId),
        hiredDevelopers: {...state.hiredDevelopers}..remove(developerId),
        payrollPriorities: {...state.payrollPriorities}..remove(developerId),
        payrollDebts: {...state.payrollDebts}..remove(developerId),
      ),
    );

    return FireDeveloperResult(
      FireDeveloperStatus.fired,
      developerId: developerId,
      severance: severance,
    );
  }
}

enum RefreshDeveloperCandidatesStatus { refreshed, notEnoughMoney }

class RefreshDeveloperCandidatesResult {
  const RefreshDeveloperCandidatesResult(this.status, {required this.cost});

  final RefreshDeveloperCandidatesStatus status;
  final int cost;

  bool get isRefreshed => status == RefreshDeveloperCandidatesStatus.refreshed;
}

class RefreshDeveloperCandidatesUseCase {
  const RefreshDeveloperCandidatesUseCase(
    this._gameSessionRepository, {
    this.cost = 100,
  });

  final GameSessionRepository _gameSessionRepository;
  final int cost;

  RefreshDeveloperCandidatesResult execute() {
    final state = _gameSessionRepository.currentState;
    if (state.money < cost) {
      return RefreshDeveloperCandidatesResult(
        RefreshDeveloperCandidatesStatus.notEnoughMoney,
        cost: cost,
      );
    }

    _gameSessionRepository.save(state.copyWith(money: state.money - cost));
    return RefreshDeveloperCandidatesResult(
      RefreshDeveloperCandidatesStatus.refreshed,
      cost: cost,
    );
  }
}
