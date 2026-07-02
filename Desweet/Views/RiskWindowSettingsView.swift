import SwiftUI
import SwiftData

/// 리스크 윈도우 알림 시간대 관리 — 설정에서 진입하는 전용 화면.
struct RiskWindowSettingsView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var notificationManager: NotificationManager
    @Query(sort: \NotificationRule.hour) private var rules: [NotificationRule]

    @State private var newRuleTime = Date.now
    @State private var showAddRule = false

    var body: some View {
        List {
            if notificationManager.authorizationStatus == .denied {
                Section {
                    Label("알림 권한이 꺼져 있습니다. 설정 앱에서 허용해 주세요.",
                          systemImage: "bell.slash")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }

            Section {
                ForEach(rules) { rule in
                    HStack {
                        Text(String(format: "%02d:%02d", rule.hour, rule.minute))
                            .font(.body.monospacedDigit())
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { rule.enabled },
                            set: { rule.enabled = $0; saveAndReschedule() }
                        ))
                        .labelsHidden()
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        context.delete(rules[index])
                    }
                    saveAndReschedule()
                }

                Button {
                    showAddRule = true
                } label: {
                    Label("시간대 추가", systemImage: "plus")
                }
            } footer: {
                Text("지정한 시간대에 개입 알림이 옵니다. 기본값은 관찰 데이터 기반 10:00 / 15:00 / 21:00입니다.")
            }
        }
        .navigationTitle("리스크 윈도우")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddRule) { addRuleSheet }
    }

    private var addRuleSheet: some View {
        NavigationStack {
            VStack {
                DatePicker("알림 시각", selection: $newRuleTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                Spacer()
            }
            .padding()
            .navigationTitle("시간대 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { showAddRule = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가") {
                        let components = Calendar.current.dateComponents([.hour, .minute], from: newRuleTime)
                        context.insert(NotificationRule(hour: components.hour ?? 0,
                                                        minute: components.minute ?? 0))
                        saveAndReschedule()
                        showAddRule = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func saveAndReschedule() {
        try? context.save()
        notificationManager.reschedule(rules: rules.map { $0 })
    }
}
