import Foundation
import SwiftData

/// 앱 UI와 알림 델리게이트가 공유하는 단일 ModelContainer.
enum SharedStore {
    static let container: ModelContainer = {
        let schema = Schema([
            CravingEvent.self,
            MealLog.self,
            SpendingEntry.self,
            NotificationRule.self,
            WakeLog.self,
        ])
        do {
            return try ModelContainer(for: schema)
        } catch {
            fatalError("ModelContainer 생성 실패: \(error)")
        }
    }()

    private static let seededKey = "didSeedDefaultRules"

    /// 첫 실행 시 기본 알림 프리셋을 시드한다 (기획서 F1: 10:00, 15:00, 21:00).
    /// 플래그 기준으로 1회만 실행 — 사용자가 모든 시간대를 지워도 되살아나지 않는다.
    @MainActor
    static func seedDefaultRulesIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        defer { UserDefaults.standard.set(true, forKey: seededKey) }

        let context = container.mainContext
        let rules = (try? context.fetch(FetchDescriptor<NotificationRule>())) ?? []
        if rules.isEmpty {
            for hour in [10, 15, 21] {
                context.insert(NotificationRule(hour: hour, minute: 0, isAdaptive: true))
            }
        } else {
            // 기존 설치 마이그레이션: 시드된 기본 프리셋을 자동 조정 대상으로 표시
            for rule in rules where rule.minute == 0 && [10, 15, 21].contains(rule.hour) {
                rule.isAdaptive = true
            }
        }
        try? context.save()
    }

    /// 자동 시간대를 최근 당김 기록 기준으로 갱신한다 (UT 피드백: 뜬금없는 기본 시간대).
    /// 사용자가 직접 추가한 시간대와 직접 지운 시간대는 건드리지 않는다.
    @MainActor
    static func syncAdaptiveRules() {
        let context = container.mainContext
        let events = (try? context.fetch(FetchDescriptor<CravingEvent>())) ?? []
        // "지금 괜찮음" 자동 로그는 실제 당김이 아니므로 시간대 계산에서 제외
        let cravingTimes = events
            .filter { $0.note != NotificationManager.okActionNote }
            .map(\.timestamp)
        let targetHours = AdaptiveWindowCalculator.hours(from: cravingTimes)
        guard !targetHours.isEmpty else { return } // 기록이 없으면 기본 프리셋 유지

        let rules = (try? context.fetch(FetchDescriptor<NotificationRule>())) ?? []
        for rule in rules where rule.isAdaptive
            && !(targetHours.contains(rule.hour) && rule.minute == 0) {
            context.delete(rule)
        }
        for hour in targetHours where !DismissedWindows.hours.contains(hour) {
            if !rules.contains(where: { $0.hour == hour && $0.minute == 0 }) {
                context.insert(NotificationRule(hour: hour, minute: 0, isAdaptive: true))
            }
        }
        try? context.save()
    }

    /// 당김 기록이 추가/삭제된 뒤 호출 — 자동 시간대와 예약 알림을 함께 갱신한다.
    @MainActor
    static func cravingLogDidChange() {
        syncAdaptiveRules()
        let rules = (try? container.mainContext.fetch(FetchDescriptor<NotificationRule>())) ?? []
        NotificationManager.shared.reschedule(rules: rules)
    }
}

/// 사용자가 지운 자동 시간대 — 같은 시간대를 다시 자동 추가하지 않는다 (UT 피드백: 삭제 가능).
enum DismissedWindows {
    private static let key = "dismissedAdaptiveHours"

    static var hours: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: key) as? [Int] ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: key) }
    }

    static func dismiss(hour: Int) {
        hours.insert(hour)
    }
}
