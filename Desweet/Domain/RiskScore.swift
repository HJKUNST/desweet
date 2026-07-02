import Foundation

/// 리스크 스코어 v1.1 — 규칙 기반 휴리스틱.
/// 앱 생명주기와 무관한 순수 함수로 유지한다 (기획서 §4).
///
/// 1차 신호는 시간대 패턴 (과거 갈망 로그 분포 + 사용자가 설정한 리스크 윈도우).
/// 식사 경과 시간은 최근 식사 기록이 있을 때만 보조 신호로 사용한다 —
/// 식사를 매번 기록하지 않는 사용자에게 "기록 없음"이 리스크 판단을 왜곡하면 안 된다.
enum RiskLevel: String {
    case low, elevated, high

    var label: String {
        switch self {
        case .low: return "낮음"
        case .elevated: return "주의"
        case .high: return "높음"
        }
    }
}

struct RiskScorer {
    /// 개인 평균 식사 간격 대비 이 비율을 넘으면 리스크 상승 (기획서 F4: 80%)
    static let elapsedRatioThreshold = 0.8
    /// 식사 기록이 없을 때 사용하는 기본 평균 식사 간격 (5시간)
    static let defaultMealInterval: TimeInterval = 5 * 3600
    /// 마지막 식사 기록이 이 시간보다 오래됐으면 식사 신호를 무시한다 (기록 누락으로 간주)
    static let mealSignalMaxAge: TimeInterval = 12 * 3600

    /// 과거 갈망 로그에서 시간대별 발생 빈도 가중치를 계산한다.
    /// - Returns: hour(0-23) → 정규화된 가중치(0...1)
    static func hourlyWeights(cravingTimestamps: [Date], calendar: Calendar = .current) -> [Int: Double] {
        guard !cravingTimestamps.isEmpty else { return [:] }
        var counts = [Int: Int]()
        for ts in cravingTimestamps {
            counts[calendar.component(.hour, from: ts), default: 0] += 1
        }
        let maxCount = Double(counts.values.max() ?? 1)
        return counts.mapValues { Double($0) / maxCount }
    }

    /// 최근 식사 기록들로 개인 평균 식사 간격을 추정한다.
    static func averageMealInterval(mealTimestamps: [Date]) -> TimeInterval {
        let sorted = mealTimestamps.sorted()
        guard sorted.count >= 2 else { return defaultMealInterval }
        // 같은 날 안에서의 연속 식사 간격만 사용 (밤 사이 간격은 왜곡 요인)
        var intervals = [TimeInterval]()
        for (a, b) in zip(sorted, sorted.dropFirst()) {
            let gap = b.timeIntervalSince(a)
            if gap > 0, gap < 12 * 3600 {
                intervals.append(gap)
            }
        }
        guard !intervals.isEmpty else { return defaultMealInterval }
        return intervals.reduce(0, +) / Double(intervals.count)
    }

    /// - Parameters:
    ///   - hourlyWeights: 과거 갈망 로그의 시간대 분포 (충분히 쌓이면 이것이 1차 신호)
    ///   - riskWindowHours: 사용자가 설정한 알림 시간대의 hour 값들.
    ///     갈망 로그가 부족한 초기(cold start)에 시간대 사전 지식(prior)으로 사용.
    static func level(now: Date,
                      lastMealTime: Date?,
                      averageInterval: TimeInterval,
                      hourlyWeights: [Int: Double],
                      riskWindowHours: [Int] = [],
                      calendar: Calendar = .current) -> RiskLevel {
        let hour = calendar.component(.hour, from: now)

        // 1차 신호: 시간대 패턴
        var score = hourlyWeights[hour] ?? 0
        if score < 0.6, riskWindowHours.contains(hour) {
            score = 0.6 // 설정된 리스크 윈도우 시간대는 최소 "주의"
        }

        // 보조 신호: 식사 경과 — 최근(12시간 이내) 기록이 있을 때만 반영
        if let lastMeal = lastMealTime {
            let elapsed = now.timeIntervalSince(lastMeal)
            if elapsed < mealSignalMaxAge {
                let ratio = elapsed / averageInterval
                if ratio >= elapsedRatioThreshold { score += 0.4 }
                if ratio >= 1.2 { score += 0.2 }
            }
        }

        switch score {
        case ..<0.5: return .low
        case ..<1.0: return .elevated
        default: return .high
        }
    }
}
