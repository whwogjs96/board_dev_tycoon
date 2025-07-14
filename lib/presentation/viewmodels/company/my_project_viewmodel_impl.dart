import 'my_project_viewmodel.dart';

class MyProjectViewModelImpl extends MyProjectViewModel {
  List<InternalProject> _internalProjects = [];

  @override
  List<InternalProject> get internalProjects => _internalProjects;

  @override
  void loadInternalProjects() {
    // TODO: 실제로는 project_screen에서 완료된 내부 프로젝트들을 가져와야 함
    _internalProjects = [
      const InternalProject(
        id: '1',
        name: '내부 관리 시스템',
        description: '회사 내부 업무 관리 시스템 구축',
        currentIncome: 5000,
        requiredCode: 10000,
        codeImprovementLevel: 1,
        featureUpgradeLevel: 1,
      ),
      const InternalProject(
        id: '2',
        name: '데이터 분석 도구',
        description: '비즈니스 데이터 분석 및 시각화 도구',
        currentIncome: 3000,
        requiredCode: 8000,
        codeImprovementLevel: 2,
        featureUpgradeLevel: 1,
      ),
    ];
    notifyListeners();
  }

  @override
  void upgradeCodeImprovement(String projectId) {
    // TODO: 코드 개선 업그레이드 로직 구현
    // - 현재 코드 개선 레벨 확인
    // - 업그레이드 비용 계산
    // - GameStateViewModel에서 코드 차감
    // - 프로젝트의 코드 개선 레벨 증가
    // - 필요 코드 양 감소 (효율성 향상)
    // - 다이얼로그로 필요한 업그레이드 비용을 보여주고 확인 버튼 요청할 것
    print('코드 개선 업그레이드: $projectId');
  }

  @override
  void upgradeFeatureAddition(String projectId) {
    // TODO: 기능 추가 업그레이드 로직 구현
    // - 현재 기능 추가 레벨 확인
    // - 업그레이드 비용 계산
    // - GameStateViewModel에서 코드 차감
    // - 프로젝트의 기능 추가 레벨 증가
    // - 초당 수익 증가
    // - 다이얼로그로 필요한 업그레이드 비용을 보여주고 확인 버튼 요청할 것
    print('기능 추가 업그레이드: $projectId');
  }
} 