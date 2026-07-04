import Foundation

/// F1 리스크 윈도우 자동 조정 — 최근 당김 기록의 시간대를 알림 시간대로 반영한다.
/// 앱 생명주기와 무관한 순수 함수로 유지한다 (RiskScorer와 동일 원칙).
enum AdaptiveWindowCalculator {
    /// 반영할 최근 기록 수 (UT 피드백: 최근 3번 기록된 시간 기준)
    static let maxRecentLogs = 3

    /// 최근 기록 3건의 시간대(hour)를 중복 없이 반환한다.
    /// 알림은 해당 정시(HH:00)에 예약되어 당김이 오기 전에 도착한다.
    static func hours(from timestamps: [Date], calendar: Calendar = .current) -> [Int] {
        let recent = timestamps.sorted(by: >).prefix(maxRecentLogs)
        var hours = [Int]()
        for ts in recent {
            let hour = calendar.component(.hour, from: ts)
            if !hours.contains(hour) { hours.append(hour) }
        }
        return hours.sorted()
    }
}
