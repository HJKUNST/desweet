import Foundation
import SwiftUI

/// F3 딜레이 타이머 상태 — 앱 재실행에도 유지되도록 종료 시각을 UserDefaults에 저장한다.
@MainActor
final class DelayTimerState: ObservableObject {
    static let shared = DelayTimerState()
    static let duration: TimeInterval = 10 * 60

    private static let endDateKey = "delayTimerEndDate"
    private static let categoryKey = "delayTimerCategory"

    @Published var endDate: Date?
    @Published var category: CravingCategory?
    /// 타이머 진행 중 제시할 대체 행동 카드 (시작 시 1장 고정)
    @Published var actionCard: String = ActionCards.random()

    private init() {
        if let saved = UserDefaults.standard.object(forKey: Self.endDateKey) as? Date {
            if saved > .now {
                endDate = saved
                if let raw = UserDefaults.standard.string(forKey: Self.categoryKey) {
                    category = CravingCategory(rawValue: raw)
                }
            } else if saved.timeIntervalSinceNow > -3600 {
                // 앱이 꺼진 사이 타이머가 끝났으면 재확인이 필요한 상태로 유지 (1시간 이내)
                endDate = saved
            } else {
                clearPersisted()
            }
        }
    }

    var isRunning: Bool {
        guard let endDate else { return false }
        return endDate > .now
    }

    /// 타이머가 끝났지만 아직 결과를 기록하지 않은 상태
    var needsCheckIn: Bool {
        guard let endDate else { return false }
        return endDate <= .now
    }

    func start(category: CravingCategory?) {
        let end = Date.now.addingTimeInterval(Self.duration)
        endDate = end
        self.category = category
        actionCard = ActionCards.random()
        UserDefaults.standard.set(end, forKey: Self.endDateKey)
        UserDefaults.standard.set(category?.rawValue, forKey: Self.categoryKey)
    }

    func finish() {
        endDate = nil
        category = nil
        clearPersisted()
        NotificationManager.shared.cancelTimerEndCheck()
    }

    private func clearPersisted() {
        UserDefaults.standard.removeObject(forKey: Self.endDateKey)
        UserDefaults.standard.removeObject(forKey: Self.categoryKey)
    }
}
