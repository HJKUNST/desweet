import Foundation
import SwiftData

// MARK: - Enums

enum CravingCategory: String, Codable, CaseIterable, Identifiable {
    case refinedCarb
    case friedSnack
    case sweetDrink
    case iceCream

    var id: String { rawValue }

    var label: String {
        switch self {
        case .refinedCarb: return "케이크·쿠키"
        case .friedSnack: return "튀긴 과자"
        case .sweetDrink: return "단 음료"
        case .iceCream: return "아이스크림"
        }
    }

    var symbol: String {
        switch self {
        case .refinedCarb: return "birthday.cake"
        case .friedSnack: return "carrot"
        case .sweetDrink: return "cup.and.saucer"
        case .iceCream: return "snowflake"
        }
    }
}

enum Outcome: String, Codable {
    case resisted
    case delayedThenResisted
    case consumed

    var label: String {
        switch self {
        case .resisted: return "참았어요"
        case .delayedThenResisted: return "미루고 참았어요"
        case .consumed: return "먹었어요"
        }
    }

    var isResistance: Bool { self != .consumed }
}

enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var label: String {
        switch self {
        case .breakfast: return "아침"
        case .lunch: return "점심"
        case .dinner: return "저녁"
        case .snack: return "간식"
        }
    }
}

// MARK: - SwiftData Models

@Model
final class CravingEvent {
    var timestamp: Date
    /// nil = 미분류 (알림 액션처럼 카테고리를 특정할 수 없는 경로의 기록)
    var category: CravingCategory?
    var outcome: Outcome
    var note: String?
    var spending: SpendingEntry?

    init(timestamp: Date = .now,
         category: CravingCategory?,
         outcome: Outcome,
         note: String? = nil,
         spending: SpendingEntry? = nil) {
        self.timestamp = timestamp
        self.category = category
        self.outcome = outcome
        self.note = note
        self.spending = spending
    }
}

@Model
final class MealLog {
    var timestamp: Date
    var mealType: MealType

    init(timestamp: Date = .now, mealType: MealType) {
        self.timestamp = timestamp
        self.mealType = mealType
    }
}

@Model
final class SpendingEntry {
    var amount: Decimal
    var currency: String
    var timestamp: Date

    init(amount: Decimal, currency: String = "KRW", timestamp: Date = .now) {
        self.amount = amount
        self.currency = currency
        self.timestamp = timestamp
    }
}

@Model
final class NotificationRule {
    var hour: Int
    var minute: Int
    var isAdaptive: Bool
    var enabled: Bool
    var copyPoolID: String

    init(hour: Int, minute: Int, isAdaptive: Bool = false, enabled: Bool = true, copyPoolID: String = "default") {
        self.hour = hour
        self.minute = minute
        self.isAdaptive = isAdaptive
        self.enabled = enabled
        self.copyPoolID = copyPoolID
    }
}

@Model
final class WakeLog {
    var wakeTime: Date

    init(wakeTime: Date = .now) {
        self.wakeTime = wakeTime
    }
}
