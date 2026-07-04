import SwiftUI
import SwiftData

/// 섭취 로그 시트 — 지출 금액 입력(F5 연동, 건너뛰기 가능).
/// 비판적 피드백 없음: "기록했다"는 사실만 긍정 강화 (기획서 §8).
struct ConsumedLogSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State var category: CravingCategory?
    @State private var amountText = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("카테고리") {
                    Picker("카테고리", selection: $category) {
                        Text("미분류").tag(CravingCategory?.none)
                        ForEach(CravingCategory.allCases) { c in
                            Text(c.label).tag(CravingCategory?.some(c))
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section {
                    TextField("금액 (원)", text: $amountText)
                        .keyboardType(.numberPad)
                } header: {
                    Text("지출 금액")
                } footer: {
                    Text("입력하지 않아도 됩니다. 기록하는 것만으로 충분해요.")
                }

                Section("메모 (선택)") {
                    TextField("상황 메모", text: $note)
                }
            }
            .navigationTitle("먹은 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("기록") { save() }
                }
            }
        }
    }

    private func save() {
        var spending: SpendingEntry?
        if let amount = Decimal(string: amountText.filter(\.isNumber)), amount > 0 {
            spending = SpendingEntry(amount: amount)
        }
        let event = CravingEvent(
            category: category,
            outcome: .consumed,
            note: note.isEmpty ? nil : note,
            spending: spending
        )
        context.insert(event)
        try? context.save()
        SharedStore.cravingLogDidChange()
        dismiss()
    }
}
