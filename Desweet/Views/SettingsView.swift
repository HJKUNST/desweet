import SwiftUI
import SwiftData

/// 설정 — 리스크 윈도우(별도 화면), 대체 행동 카드 편집.
struct SettingsView: View {
    @Query private var rules: [NotificationRule]

    @State private var newCardText = ""
    @State private var customCards = ActionCards.custom

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        RiskWindowSettingsView()
                    } label: {
                        HStack {
                            Label("리스크 윈도우", systemImage: "bell.badge")
                            Spacer()
                            Text(windowSummary)
                                .foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("개입 알림이 오는 시간대를 관리합니다.")
                }

                actionCardSection
                aboutSection
            }
            .navigationTitle("모니터링")
        }
    }

    private var windowSummary: String {
        let enabled = rules.filter(\.enabled)
        return enabled.isEmpty ? "꺼짐" : "\(enabled.count)개"
    }

    // MARK: - 대체 행동 카드 (F3)

    private var actionCardSection: some View {
        Section {
            ForEach(ActionCards.defaults, id: \.self) { card in
                Text(card).foregroundStyle(.secondary)
            }
            ForEach(customCards, id: \.self) { card in
                Text(card)
            }
            .onDelete { indexSet in
                customCards.remove(atOffsets: indexSet)
                ActionCards.custom = customCards
            }
            HStack {
                TextField("나만의 대체 행동 추가", text: $newCardText)
                Button("추가") {
                    let trimmed = newCardText.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    customCards.append(trimmed)
                    ActionCards.custom = customCards
                    newCardText = ""
                }
                .disabled(newCardText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        } header: {
            Text("대체 행동 카드")
        } footer: {
            Text("타이머 진행 중 무작위로 1장이 제시됩니다.")
        }
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("버전", value: "0.1.0 (M1 MVP)")
        } footer: {
            Text("이 앱은 습관 도구이며 의료 기기가 아닙니다.")
        }
    }
}
