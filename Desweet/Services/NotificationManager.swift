import Foundation
import UserNotifications
import SwiftData

/// F1 리스크 윈도우 알림 — 로컬 알림 스케줄링과 액션 처리.
@MainActor
final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    static let categoryID = "CRAVING_INTERVENTION"
    static let actionOK = "ACTION_OK"          // 지금 괜찮음 → 저항 성공 자동 로그
    static let actionCraving = "ACTION_CRAVING" // 당김 → 갈망 로그 + 딜레이 타이머 시작
    static let actionAte = "ACTION_ATE"         // 먹었음 → 섭취 로그 화면 딥링크

    /// "지금 괜찮음" 자동 로그 식별 마커 — 실제 당김이 아니므로 자동 시간대 계산에서 제외된다.
    static let okActionNote = "알림 액션에서 기록"

    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    /// 알림 액션 "먹었음"으로 진입 시 섭취 로그 화면을 띄우기 위한 플래그
    @Published var pendingConsumedLog = false

    private override init() {
        super.init()
    }

    func configure() {
        UNUserNotificationCenter.current().delegate = self
        registerCategory()
        Task { await refreshAuthorizationStatus() }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            return false
        }
    }

    private func registerCategory() {
        let ok = UNNotificationAction(identifier: Self.actionOK, title: "지금 괜찮음")
        let craving = UNNotificationAction(identifier: Self.actionCraving, title: "당김")
        let ate = UNNotificationAction(identifier: Self.actionAte, title: "먹었음",
                                       options: [.foreground])
        let category = UNNotificationCategory(identifier: Self.categoryID,
                                              actions: [ok, craving, ate],
                                              intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    /// 활성화된 규칙 전체를 재예약한다. 재예약 시점마다 카피가 로테이션된다.
    func reschedule(rules: [NotificationRule]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        for rule in rules where rule.enabled {
            let content = UNMutableNotificationContent()
            content.title = "Desweet"
            content.body = NotificationCopy.next()
            content.categoryIdentifier = Self.categoryID
            content.sound = .default
            // 긴급 알림이 아니므로 time-sensitive를 사용하지 않는다 (기획서 F1 수용 기준)
            content.interruptionLevel = .active

            var components = DateComponents()
            components.hour = rule.hour
            components.minute = rule.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

            let request = UNNotificationRequest(
                identifier: "riskWindow-\(rule.hour)-\(rule.minute)",
                content: content,
                trigger: trigger
            )
            center.add(request)
        }
    }

    /// F3 타이머 종료 재확인 알림 (앱이 백그라운드일 때 대비)
    func scheduleTimerEndCheck(after seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "10분이 지났습니다"
        content.body = "아직 당기시나요? 앱에서 결과를 기록해 주세요."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "delayTimerEnd", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelTimerEndCheck() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["delayTimerEnd"])
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let actionID = response.actionIdentifier
        await MainActor.run {
            switch actionID {
            case Self.actionOK:
                // 앱 실행 없이 저항 성공 자동 로그 (카테고리 미분류)
                let context = SharedStore.container.mainContext
                context.insert(CravingEvent(category: nil, outcome: .resisted,
                                            note: Self.okActionNote))
                try? context.save()
            case Self.actionCraving:
                // 갈망 발생 로그 없이 타이머만 시작 — 결과는 타이머 종료 시 기록
                DelayTimerState.shared.start(category: nil)
                self.scheduleTimerEndCheck(after: DelayTimerState.duration)
            case Self.actionAte:
                self.pendingConsumedLog = true
            default:
                break // 알림 본문 탭 → 앱 열기만
            }
        }
    }
}
