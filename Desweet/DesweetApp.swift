import SwiftUI
import SwiftData

@main
struct DesweetApp: App {
    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var timerState = DelayTimerState.shared

    init() {
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(notificationManager)
                .environmentObject(timerState)
                .task {
                    SharedStore.seedDefaultRulesIfNeeded()
                    SharedStore.syncAdaptiveRules()
                    await rescheduleNotifications()
                }
        }
        .modelContainer(SharedStore.container)
    }

    /// 앱 실행 시마다 재예약 — 카피 풀이 로테이션된다.
    @MainActor
    private func rescheduleNotifications() async {
        guard await NotificationManager.shared.requestAuthorization() else { return }
        let context = SharedStore.container.mainContext
        let rules = (try? context.fetch(FetchDescriptor<NotificationRule>())) ?? []
        NotificationManager.shared.reschedule(rules: rules)
    }
}
