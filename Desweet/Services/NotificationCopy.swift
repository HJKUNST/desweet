import Foundation

/// 알림 카피 풀 (기획서 부록 A).
/// 명령형이 아닌 지연 유도형. 로테이션으로 둔감화를 지연시킨다.
enum NotificationCopy {
    static let pool: [String] = [
        "지금의 피곤함, 10분 뒤에도 같을까요?",
        "물 한 잔 먼저. 결정은 그 다음에.",
        "이 갈망의 정점은 몇 분 안에 지나갑니다.",
        "지금은 예측된 시간대입니다. 잠깐만 미뤄볼까요?",
        "결정을 10분만 미뤄도 절반은 성공입니다.",
    ]

    /// 재예약 시점마다 다른 카피가 선택되도록 로테이션 인덱스를 저장한다.
    /// (반복 로컬 알림은 콘텐츠가 고정이므로, 앱 실행 시 재예약하며 카피를 교체하는 방식)
    static func next() -> String {
        let key = "notificationCopyRotationIndex"
        let index = UserDefaults.standard.integer(forKey: key)
        UserDefaults.standard.set((index + 1) % pool.count, forKey: key)
        return pool[index % pool.count]
    }
}

/// 대체 행동 카드 기본 세트 (기획서 부록 B). "각성 기능을 대체"하는 행동 위주.
enum ActionCards {
    static let defaults: [String] = [
        "물 한 잔 + 목·어깨 스트레칭 3분",
        "계단 1개 층 왕복",
        "창문 열고 환기, 느린 호흡 10회",
        "5분 산책 (실외 불가 시 실내 왕복)",
    ]

    private static let customKey = "customActionCards"

    static var all: [String] {
        defaults + custom
    }

    static var custom: [String] {
        get { UserDefaults.standard.stringArray(forKey: customKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: customKey) }
    }

    static func random() -> String {
        all.randomElement() ?? defaults[0]
    }
}
