# Desweet

An iOS habit app for sugar cravings. When I wanted something sweet after lunch, I rarely felt like filling out a food diary, so Desweet logs the craving and starts a ten-minute timer in two taps.

![Desweet home screen: today's resisted cravings and streak, and six craving types to log with one tap.](https://lkkunst1.xyz/works/more/desweet.webp)

- Estimates when a craving is likely from the time of day and the last meal, and sends a reminder in that window
- Six craving types on the first screen; a second tap starts the timer and suggests something else to do
- SwiftUI and SwiftData, iOS 17+; the log stays on the device

Build: `xcodegen generate`, then open `Desweet.xcodeproj` (details below).

Case study: [lkkunst1.xyz/works/more/desweet](https://lkkunst1.xyz/works/more/desweet)

---

## 한국어

당 갈망(craving)의 리스크 윈도우를 예측하고, 섭취 결정 이전에 개입하는 개인용 습관 앱.
기획서: `당중독-탈출-앱-기획서.md.docx` (M1 MVP 범위 구현 — F1/F2/F3, iOS)

## 빌드

```bash
xcodegen generate   # project.yml → Desweet.xcodeproj (파일 추가/삭제 시 재실행)
open Desweet.xcodeproj

# CLI 빌드/테스트
xcodebuild -project Desweet.xcodeproj -scheme Desweet \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -project Desweet.xcodeproj -scheme Desweet \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

요구사항: Xcode 26+, iOS 17+, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## 구조

```
Desweet/
├── DesweetApp.swift          # 엔트리 — 실행 시 알림 재예약(카피 로테이션)
├── Models/Models.swift       # SwiftData: CravingEvent, MealLog, SpendingEntry, NotificationRule, WakeLog
├── Domain/                   # 순수 함수 (단위 테스트 대상)
│   ├── RiskScore.swift       # 리스크 스코어 v1 — 규칙 기반 (식사 간격 80% + 시간대 가중치)
│   └── Streak.swift          # 기록 스트릭, 저항 성공률
├── Services/
│   ├── NotificationManager.swift  # F1 — 반복 로컬 알림, 액션 3종(괜찮음/당김/먹었음)
│   ├── NotificationCopy.swift     # 알림 카피 풀 + 대체 행동 카드
│   ├── DelayTimerState.swift      # F3 — 타이머 상태 (재실행에도 유지)
│   └── SharedStore.swift          # 공유 ModelContainer + 기본 알림 프리셋 시드
└── Views/
    ├── HomeView.swift        # F2 — 2탭 갈망 로그, 리스크 카드, 식사 기록
    ├── DelayTimerView.swift  # F3 — 10분 카운트다운 + 대체 행동 카드 + 재확인
    ├── ConsumedLogSheet.swift # 섭취 기록 + 지출 입력(F5 연동 준비)
    ├── HistoryView.swift     # 기록 목록, 스트릭, 성공률
    └── SettingsView.swift    # 알림 시간대 관리, 대체 행동 카드 편집
```

## 로드맵 현황

- [x] **M1 MVP** — F1 리스크 윈도우 알림, F2 갈망 로그(2탭), F3 딜레이 타이머
- [ ] **M2 적응** — F4 식사 간격 기반 적응형 알림 재예약, F5 지출 누적/절약액, WakeLog 단축어
- [ ] **M3 가시화** — F6 통계 대시보드(Swift Charts 히트맵), F7 위젯/macOS 메뉴바
- [ ] **M4 자동화** — F8 App Intents, CloudKit 동기화

### M1에서 의도적으로 미룬 것

- **Live Activity** (F3 잠금화면 타이머) — 위젯 익스텐션 타깃 필요, M3 위젯 작업과 함께 진행
- **반복 알림의 회차별 카피 로테이션** — 로컬 반복 알림은 콘텐츠가 고정이므로, 현재는 앱 실행 시 재예약하며 카피를 교체. F4 구현 시 자연 해소(식사 기록마다 재예약)
- **알림 액션의 카테고리 태깅** — 알림에서 바로 기록하면 카테고리 미분류(nil)로 저장
