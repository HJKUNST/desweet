import XCTest
@testable import Desweet

final class RiskScoreTests: XCTestCase {
    let calendar = Calendar.current

    func testLowRiskRightAfterMeal() {
        let now = Date.now
        let level = RiskScorer.level(
            now: now,
            lastMealTime: now.addingTimeInterval(-30 * 60),
            averageInterval: 5 * 3600,
            hourlyWeights: [:]
        )
        XCTAssertEqual(level, .low)
    }

    func testMealSignalAloneStaysLowUntilWellOverdue() {
        let now = Date.now
        // 식사 신호는 보조 — 간격의 90%만으로는 리스크를 올리지 않는다
        let at90 = RiskScorer.level(
            now: now,
            lastMealTime: now.addingTimeInterval(-4.5 * 3600),
            averageInterval: 5 * 3600,
            hourlyWeights: [:]
        )
        XCTAssertEqual(at90, .low)

        // 간격의 130%를 넘으면 식사 신호만으로 "주의"
        let at130 = RiskScorer.level(
            now: now,
            lastMealTime: now.addingTimeInterval(-6.5 * 3600),
            averageInterval: 5 * 3600,
            hourlyWeights: [:]
        )
        XCTAssertEqual(at130, .elevated)
    }

    func testStaleMealLogIgnored() {
        let now = Date.now
        // 12시간 넘은 식사 기록은 누락으로 간주 — 리스크에 반영하지 않음
        let level = RiskScorer.level(
            now: now,
            lastMealTime: now.addingTimeInterval(-20 * 3600),
            averageInterval: 5 * 3600,
            hourlyWeights: [:]
        )
        XCTAssertEqual(level, .low)
    }

    func testRiskWindowHourGivesElevatedPrior() {
        let now = Date.now
        let hour = calendar.component(.hour, from: now)
        // 갈망 로그가 없어도 설정된 알림 시간대면 최소 "주의"
        let level = RiskScorer.level(
            now: now,
            lastMealTime: nil,
            averageInterval: 5 * 3600,
            hourlyWeights: [:],
            riskWindowHours: [hour]
        )
        XCTAssertEqual(level, .elevated)
    }

    func testHourlyWeightAloneCanReachHigh() {
        let now = Date.now
        let hour = calendar.component(.hour, from: now)
        // 갈망 이력상 최고 빈도 시간대는 식사 기록 없이도 "높음"
        let level = RiskScorer.level(
            now: now,
            lastMealTime: nil,
            averageInterval: 5 * 3600,
            hourlyWeights: [hour: 1.0]
        )
        XCTAssertEqual(level, .high)
    }

    func testHighWhenLongElapsedAndHighRiskHour() {
        let now = Date.now
        let hour = calendar.component(.hour, from: now)
        let level = RiskScorer.level(
            now: now,
            lastMealTime: now.addingTimeInterval(-7 * 3600),
            averageInterval: 5 * 3600,
            hourlyWeights: [hour: 1.0]
        )
        XCTAssertEqual(level, .high)
    }

    func testAverageMealIntervalIgnoresOvernightGaps() {
        let base = calendar.startOfDay(for: .now)
        let meals = [
            base.addingTimeInterval(8 * 3600),   // 08:00
            base.addingTimeInterval(12 * 3600),  // 12:00 (+4h)
            base.addingTimeInterval(19 * 3600),  // 19:00 (+7h)
            base.addingTimeInterval(32 * 3600),  // 다음날 08:00 (+13h → 제외)
        ]
        let avg = RiskScorer.averageMealInterval(mealTimestamps: meals)
        XCTAssertEqual(avg, 5.5 * 3600, accuracy: 1)
    }

    func testDefaultIntervalWhenNoMeals() {
        XCTAssertEqual(RiskScorer.averageMealInterval(mealTimestamps: []),
                       RiskScorer.defaultMealInterval)
    }

    func testHourlyWeightsNormalized() {
        var comps = calendar.dateComponents([.year, .month, .day], from: .now)
        comps.hour = 15
        let at15 = calendar.date(from: comps)!
        comps.hour = 21
        let at21 = calendar.date(from: comps)!

        let weights = RiskScorer.hourlyWeights(cravingTimestamps: [at15, at15, at21])
        XCTAssertEqual(weights[15], 1.0)
        XCTAssertEqual(weights[21], 0.5)
    }
}

final class AdaptiveWindowTests: XCTestCase {
    let calendar = Calendar.current

    private func log(hour: Int, daysAgo: Int) -> Date {
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: .now))!
        return calendar.date(byAdding: .hour, value: hour, to: day)!
    }

    func testTakesHoursOfThreeMostRecentLogs() {
        let logs = [
            log(hour: 9, daysAgo: 3), // 4번째로 최근 — 제외
            log(hour: 21, daysAgo: 2),
            log(hour: 15, daysAgo: 1),
            log(hour: 11, daysAgo: 0),
        ]
        XCTAssertEqual(AdaptiveWindowCalculator.hours(from: logs), [11, 15, 21])
    }

    func testDeduplicatesSameHour() {
        let logs = [
            log(hour: 15, daysAgo: 2),
            log(hour: 15, daysAgo: 1),
            log(hour: 21, daysAgo: 0),
        ]
        XCTAssertEqual(AdaptiveWindowCalculator.hours(from: logs), [15, 21])
    }

    func testEmptyLogsGiveNoWindows() {
        XCTAssertEqual(AdaptiveWindowCalculator.hours(from: []), [])
    }
}

final class StreakTests: XCTestCase {
    let calendar = Calendar.current

    private func daysAgo(_ n: Int) -> Date {
        calendar.date(byAdding: .day, value: -n, to: calendar.startOfDay(for: .now))!
    }

    func testEmptyLogsZeroStreak() {
        XCTAssertEqual(StreakCalculator.recordingStreak(logDates: []), 0)
    }

    func testConsecutiveDaysIncludingToday() {
        let logs = [daysAgo(0), daysAgo(1), daysAgo(2)]
        XCTAssertEqual(StreakCalculator.recordingStreak(logDates: logs), 3)
    }

    func testStreakSurvivesWhenTodayNotYetLogged() {
        let logs = [daysAgo(1), daysAgo(2)]
        XCTAssertEqual(StreakCalculator.recordingStreak(logDates: logs), 2)
    }

    func testBrokenStreak() {
        let logs = [daysAgo(0), daysAgo(2), daysAgo(3)]
        XCTAssertEqual(StreakCalculator.recordingStreak(logDates: logs), 1)
    }

    func testResistanceRate() {
        let outcomes: [Outcome] = [.resisted, .delayedThenResisted, .consumed, .consumed]
        XCTAssertEqual(StreakCalculator.resistanceRate(outcomes: outcomes)!, 0.5, accuracy: 0.001)
        XCTAssertNil(StreakCalculator.resistanceRate(outcomes: []))
    }
}
