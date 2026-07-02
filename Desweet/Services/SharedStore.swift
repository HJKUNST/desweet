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

    /// 첫 실행 시 기본 알림 프리셋을 시드한다 (기획서 F1: 10:00, 15:00, 21:00).
    @MainActor
    static func seedDefaultRulesIfNeeded() {
        let context = container.mainContext
        let count = (try? context.fetchCount(FetchDescriptor<NotificationRule>())) ?? 0
        guard count == 0 else { return }
        for (hour, minute) in [(10, 0), (15, 0), (21, 0)] {
            context.insert(NotificationRule(hour: hour, minute: minute))
        }
        try? context.save()
    }
}
