# Flutter 구현 계획

## 목표 구조

초기 구현은 단순하고 테스트 가능한 구조를 우선합니다.

```text
lib/
  main.dart
  core/
    constants/
    utils/
  domain/
    entities/
    services/
  data/
    seed/
    repositories/
  presentation/
    viewmodels/
    views/
    widgets/
```

## 주요 엔티티

```text
Developer
Project
OutsourceProject
ProductProject
RunningProduct
WelfareItem
Buff
CompanyState
GameTickResult
```

## 상태 관리 후보

초기 버전은 `ChangeNotifier` 또는 `Riverpod` 중 하나를 선택합니다.

권장안:

- MVP: `ChangeNotifier`
- 확장 버전: `Riverpod`

게임 상태가 초 단위로 갱신되므로 화면별 구독 범위를 잘게 나누는 구조가 필요합니다.

## 게임 틱

기본 틱은 1초 단위로 처리합니다.

```text
1초마다:
1. 개발자 코드 생산량 계산
2. 버프 보정 적용
3. 운영 프로젝트 유지 코드 우선 투입
4. 남는 코드로 진행 중 프로젝트 진행도 증가
5. 운영 프로젝트 수익 지급
6. 월급 타이머 감소
7. 이벤트 확률 체크
```

## 클릭 처리

클릭은 즉시 코드 입력으로 처리합니다.

```text
클릭:
1. 클릭 코드량 계산
2. 유지 코드 부족분이 있으면 먼저 보전
3. 남는 코드가 있으면 진행 중 프로젝트에 투입
4. UI 진행도 갱신
```

## 저장

로컬 저장은 MVP에서 `shared_preferences`를 사용합니다.

저장 대상:

- 돈
- 고용 개발자 목록
- 완료/운영 프로젝트 목록
- 구매한 복지
- 활성 지속 복지
- 진행 중 프로젝트와 진행도
- 마지막 접속 시간

## 오프라인 보상

앱 종료 후 복귀 시 마지막 저장 시간 기준으로 오프라인 보상을 계산합니다.

```text
오프라인 보상 = 오프라인 시간 * 초당 순수익 * 오프라인 효율
```

초기 오프라인 효율은 25%로 제한합니다.

## MVP 범위

1. 클릭으로 코드 입력
2. 외주 프로젝트 완료와 보상
3. 개발자 고용과 자동 코드 생산
4. 개발 프로젝트 완료와 지속 수익
5. 유지 코드 부족 페널티
6. 월급 지급과 체불 퇴사
7. 복지 점수와 고용 조건

## 이후 확장

- 랜덤 이벤트
- 개발자 특성
- 일시 버프
- 오프라인 보상
- 업적
- 프로젝트 도감
- 회사 평판
- 엔딩 또는 환생 시스템
