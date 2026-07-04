# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 프로젝트

Desweet — 당 갈망(craving)의 리스크 윈도우를 예측하고 섭취 결정 이전에 개입하는 개인용 iOS 습관 앱. SwiftUI + SwiftData, iOS 17+, Swift 5.10. 기획서는 `당중독-탈출-앱-기획서.md.docx`, 로드맵/구조 개요는 `README.md` 참고 (M1 MVP 완료, M2 적응형 알림 진행 중).

## 빌드 & 테스트

Xcode 프로젝트는 XcodeGen으로 생성된다. **`project.pbxproj`를 직접 수정하지 말 것** — 파일을 추가/삭제하면 `project.yml`이 소스를 디렉터리 단위로 참조하므로 재생성만 하면 된다:

```bash
xcodegen generate   # project.yml → Desweet.xcodeproj (파일 추가/삭제 시 필수)

# 빌드
xcodebuild -project Desweet.xcodeproj -scheme Desweet \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# 전체 테스트
xcodebuild -project Desweet.xcodeproj -scheme Desweet \
  -destination 'platform=iOS Simulator,name=iPhone 17' test

# 단일 테스트 클래스/케이스
xcodebuild -project Desweet.xcodeproj -scheme Desweet \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  test -only-testing:DesweetTests/RiskScoreTests/testLowRiskRightAfterMeal
```

## 아키텍처

레이어링 원칙: **Domain/은 순수 함수만** (앱 생명주기·SwiftData 의존 금지) — `RiskScorer`, `AdaptiveWindowCalculator`, `Streak`이 이 규칙을 따르며, 단위 테스트(`DesweetTests/DomainTests.swift`)는 이 레이어만 대상으로 한다. 새 계산 로직도 여기에 순수 함수로 추가하고 테스트를 붙인다.

### 데이터 흐름의 중심: SharedStore

`SharedStore`(enum, `Services/SharedStore.swift`)가 UI와 알림 델리게이트가 공유하는 **단일 ModelContainer**를 소유한다. SwiftData 모델은 전부 `Models/Models.swift`에 있다 (CravingEvent, MealLog, SpendingEntry, NotificationRule, WakeLog).

갈망 기록이 추가/삭제되면 반드시 `SharedStore.cravingLogDidChange()`를 호출해야 한다 — 이것이 적응형 시간대 동기화(`syncAdaptiveRules`)와 알림 재예약을 함께 트리거하는 유일한 경로다.

### 알림 시스템 (F1)

- `NotificationManager`(싱글턴, `@MainActor`)가 반복 로컬 알림 + 액션 3종을 처리: 괜찮음(저항 성공 자동 로그), 당김(갈망 로그 + 딜레이 타이머), 먹었음(`pendingConsumedLog` 플래그로 섭취 로그 화면 딥링크).
- **카피 로테이션 트릭**: 로컬 반복 알림은 콘텐츠가 고정이므로, 앱 실행 시(`DesweetApp.task`)와 갈망 기록 변경 시마다 전체 재예약하며 `NotificationCopy` 풀에서 카피를 교체한다.
- "지금 괜찮음" 자동 로그는 `note == NotificationManager.okActionNote` 마커로 식별되며, 실제 당김이 아니므로 적응형 시간대 계산에서 제외된다.

### 적응형 시간대 (M2)

`NotificationRule.isAdaptive == true`인 규칙만 자동 관리 대상이다. `AdaptiveWindowCalculator`가 최근 당김 기록 3건의 시간대를 계산하고, `syncAdaptiveRules`가 규칙을 갱신한다. 사용자가 직접 추가한 규칙(isAdaptive=false)과 직접 지운 시간대(`DismissedWindows`, UserDefaults 저장)는 절대 건드리지 않는다 — UT 피드백에서 나온 제약.

## 컨벤션

- 코드 주석·커밋 메시지·UI 문자열 모두 한국어. 주석에는 해당 기능 번호(F1~F8)와 결정 배경(UT 피드백 등)을 남기는 스타일을 따른다.
- 효용이 불확실한 지표/기능은 UI에 추가하지 않는다 — 새 지표를 추가하기 전에 사용자에게 확인할 것.
