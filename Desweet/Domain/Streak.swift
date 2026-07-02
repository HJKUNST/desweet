import Foundation

/// 스트릭은 "섭취 0일"이 아니라 "로그 기록 연속일" 기준 (기획서 F6).
/// 기록 행위 자체를 보상 대상으로 삼는다.
enum StreakCalculator {
    /// 로그가 존재하는 날짜들의 연속일 수를 계산한다.
    /// 오늘 기록이 없으면 어제까지의 연속을 유지한 것으로 본다 (아직 하루가 끝나지 않았으므로).
    static func recordingStreak(logDates: [Date], today: Date = .now, calendar: Calendar = .current) -> Int {
        let days = Set(logDates.map { calendar.startOfDay(for: $0) })
        guard !days.isEmpty else { return 0 }

        var cursor = calendar.startOfDay(for: today)
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    /// 저항 성공률 = (저항 + 지연 후 저항) / 전체 갈망 이벤트
    static func resistanceRate(outcomes: [Outcome]) -> Double? {
        guard !outcomes.isEmpty else { return nil }
        let resisted = outcomes.filter(\.isResistance).count
        return Double(resisted) / Double(outcomes.count)
    }
}
