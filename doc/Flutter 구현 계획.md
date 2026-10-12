# Flutter 구현 계획

## 목표 구조

Flutter 공식 앱 아키텍처 가이드의 관심사 분리와 MVVM 구조를 적용합니다.

참고: https://docs.flutter.dev/app-architecture/guide

```text
lib/
  main.dart
  config/
    dependencies.dart
  ui/
    app/
      board_dev_tycoon_app.dart
      game_runtime_lifecycle_controller.dart
    core/
      themes/
      widgets/
    main_shell/
      main_shell_screen.dart
      main_shell_view_model.dart
    workspace/
      workspace_screen.dart
      workspace_view_model.dart
      workspace_ui_state.dart
      widgets/
    projects/
      projects_screen.dart
      projects_view_model.dart
      projects_ui_state.dart
      widgets/
    developers/
      developers_screen.dart
      developers_view_model.dart
      developers_ui_state.dart
      widgets/
    company/
      company_screen.dart
      company_view_model.dart
      company_ui_state.dart
      widgets/
  domain/
    models/
    services/
    use_cases/
  data/
    repositories/
    services/
    models/
```

## 계층 책임

| 계층 | 책임 |
| --- | --- |
| View | UI 렌더링, 애니메이션, 반응형 배치, 사용자 이벤트 전달 |
| ViewModel | UI 상태 관리, Repository 데이터 변환, 사용자 명령 제공 |
| Repository | 앱 데이터의 단일 진실 공급원, 캐시와 오류 처리 |
| Service | JSON 에셋, 로컬 저장소, 시스템 시간 등 외부 데이터 접근 |
| Use Case | 게임 틱, 코드 분배, 급여, 고용 등 복잡하고 재사용되는 게임 규칙 |

의존성은 `View -> ViewModel -> Use Case/Repository -> Service` 방향으로만 흐릅니다.

- View는 게임 수치를 직접 계산하지 않습니다.
- ViewModel은 JSON이나 플랫폼 저장소에 직접 접근하지 않습니다.
- Service는 게임 규칙을 처리하지 않습니다.
- Repository끼리 직접 참조하지 않습니다.
- 여러 Repository를 조합하는 복잡한 계산은 Use Case에 둡니다.
- 의존성은 `config/dependencies.dart`에서 생성하고 생성자로 주입합니다.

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

## 상태 관리

MVP는 Flutter SDK의 `ChangeNotifier`와 `ListenableBuilder`를 사용합니다. 외부 상태 관리 패키지 없이 View와 ViewModel의 경계를 먼저 안정화합니다.

게임 상태가 초 단위로 갱신되므로 화면별 구독 범위를 잘게 나누는 구조가 필요합니다.

## 게임 틱

기본 틱은 1초 단위로 처리합니다.

온라인 틱과 오프라인 정산은 반드시 하나의 세션 트랜잭션에서 아래 순서를 지킵니다. 자동 생산과 비용 정산을 별도 타이머로 실행하지 않으며, 같은 시간 구간의 운영 수익을 먼저 지급한 뒤 비용을 차감합니다.

```text
1초마다:
1. 개발자 코드 생산량 계산
2. 버프 보정 적용
3. 운영 프로젝트 유지 코드 우선 투입
4. 남는 코드로 진행 중 프로젝트 진행도 증가
5. 운영 프로젝트 수익 지급
6. 운영 수익까지 반영된 잔액을 기준으로 지속 복지 비용 정산
7. 돈이 부족하면 복지를 우선순위에 따라 자동 비활성화
8. 복지 정산 후 남은 잔액에서 직원 인건비 차감
9. 부족한 인건비를 직원별 체불로 누적하고 퇴사 상태 갱신
```

고정 순서는 `코드 생산 및 운영 수익 지급 -> 복지 유지비와 자동 비활성화 -> 직원 인건비와 체불/퇴사`입니다. 트랜잭션 충돌로 재시도되더라도 이 순서 전체를 최신 상태에서 다시 계산합니다.

액티브 이벤트 발생 조건은 1초 경제 틱과 분리된 별도 주기로 검사합니다. 이벤트 효과가 활성화되어 있으면 다음 통합 게임 틱의 생산량 계산에 반영됩니다.

## 클릭 처리

클릭은 즉시 코드 입력으로 처리합니다.

플레이어는 올라운더로 취급합니다. 현재 프로젝트가 시작된 상태라면 안드로이드, iOS, 웹, 서버 구분 없이 클릭 코드를 투입할 수 있습니다. 파트 조건은 프로젝트 시작 가능 여부에만 사용하고 클릭 코드 계산에는 사용하지 않습니다.

```text
클릭:
1. 클릭 코드량 계산
2. 진행 중 프로젝트에 투입
3. UI 진행도 갱신
```

클릭 코드는 운영 프로젝트 유지 코드 부족분을 보전하지 않습니다. 유지 코드는 통합 게임 틱의 자동 생산 코드로만 충족합니다.

## 저장

로컬 저장은 MVP에서 `shared_preferences`의 `SharedPreferencesAsync` API를 사용합니다. 저장 데이터는 JSON 문자열 하나로 관리하고 `schemaVersion`을 포함합니다.

저장 대상:

- 돈
- 고용 개발자 목록
- 완료/운영 프로젝트 목록
- 구매한 복지
- 활성 지속 복지
- 진행 중 프로젝트와 진행도
- 마지막 접속 시간

### 저장 흐름

```text
앱 시작
-> LocalSaveService에서 JSON 조회
-> GameSaveDto 검증 및 GameSessionState 복원
-> runApp 이후 내부 시작 화면 표시
-> 복원 완료 후 실제 게임 화면으로 전환

게임 상태 변경
-> PersistentGameSessionRepository 상태 갱신
-> 변경 이벤트 발행
-> 순서가 보장된 저장 큐에서 SharedPreferencesAsync에 자동 저장
```

손상된 저장 데이터 복구, 새 게임 초기화, 스키마 마이그레이션은 저장 기능 3단계에서 구현합니다.

## 오프라인 보상

앱이 실제 백그라운드 상태인 `paused` 또는 `hidden`으로 이동하면 해당 시점부터 오프라인으로 취급합니다. 앱 프로세스가 유지된 채 복귀하면 백그라운드 진입 시각부터, 프로세스가 종료된 뒤 다시 실행되면 마지막 저장 시각부터 오프라인 정산을 계산합니다. 일시적인 포커스 손실에도 발생할 수 있는 `inactive`만으로는 오프라인 상태를 시작하지 않습니다.

백그라운드 진입 시 통합 게임 틱과 액티브 이벤트 발생 타이머를 먼저 일시정지하고 이미 실행 중인 틱이 끝난 다음 저장 체크포인트를 기록합니다. `resumed` 복귀 시에는 체크포인트부터 복귀 시각까지 정산하고 결과를 저장한 뒤 타이머를 재시작합니다. 생명주기 이벤트는 직렬화하여 `hidden -> paused` 같은 중복 통지나 빠른 상태 전환이 정산을 두 번 실행하지 않게 합니다.

오프라인 전용 보너스 공식을 따로 쓰지 않고, 온라인 틱과 같은 코드 생산/수익/비용 흐름을 경과 시간만큼 적용합니다.

```text
정산 시간 = min(마지막 저장 이후 경과 시간, 12시간)
오프라인 정산 = 정산 시간 동안의 자동 코드 생산 + 운영 수익 + 인건비/복지 비용 처리
```

오프라인 정산에는 다음 항목이 포함됩니다.

- 개발자 자동 코드 생산
- 운영 프로젝트 유지 코드 투입과 수익 지급
- 현재 진행 프로젝트 진행도 증가와 완료 처리
- 직원 인건비 차감과 체불 누적
- 복지 유지 비용 차감과 자동 비활성화
- 체불 비율에 따른 퇴사 처리

액티브 이벤트 효과는 오프라인 정산에 적용하지 않습니다. 이벤트 시간은 백그라운드에서도 흐르지만, 효과는 앱 실행 중 온라인 틱에서만 반영합니다.

오프라인 정산 상한은 현재 구현 기준 12시간입니다.

정산 중 인센티브가 만료되거나 프로젝트가 완료되고, 자금 부족으로 복지가 비활성화되거나 직원이 퇴사하면 해당 시점 이후에는 변경된 생산·수익·비용 흐름을 적용합니다. 상태가 유지되는 시간은 구간 단위로 계산하고 최초 전환 시점만 탐색하므로, 12시간을 1초 단위로 반복하지 않습니다. 전체 정산 결과는 하나의 세션 트랜잭션으로 저장합니다.

복귀 정산 중에는 현재 화면을 유지한 채 입력만 잠시 차단하고 상단 진행 표시를 노출합니다. 시작 화면으로 되돌아가거나 전체 탭 데이터를 다시 로드하지 않습니다.

## MVP 범위

1. 클릭으로 코드 입력
2. 직원 없이 가능한 초급 외주 프로젝트 완료와 보상
3. 개발자 고용과 자동 코드 생산
4. 개발 프로젝트 완료와 지속 수익
5. 유지 코드 부족 페널티
6. 지속 인건비 차감과 체불 퇴사
7. 복지 점수와 고용 조건

## 이후 확장

액티브 이벤트와 개발자 특성은 MVP 이후 구현을 마쳤습니다.

- 인센티브 종류 확장
- 오프라인 정산 고도화
- 업적
- 프로젝트 도감
- 회사 평판
- 엔딩 또는 환생 시스템
