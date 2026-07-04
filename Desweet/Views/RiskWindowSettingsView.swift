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
                        if rule.isAdaptive {
                            Text("자동")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.tint.opacity(0.15), in: Capsule())
                                .foregroundStyle(.tint)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { rule.enabled },
                            set: { rule.enabled = $0; saveAndReschedule() }
                        ))
                        .labelsHidden()
                    }
                }
                .onDelete(perform: delete)

                Button {
                    showAddRule = true
                } label: {
                    Label("시간대 추가", systemImage: "plus")
                }
            } footer: {
                Text("지정한 시간대에 개입 알림이 옵니다. \"자동\" 시간대는 최근 당김 기록 3건의 시간을 따라 조정되며, 왼쪽으로 밀거나 편집을 눌러 지울 수 있습니다. 지운 자동 시간대는 다시 생기지 않습니다.")
            }
        }
        .navigationTitle("리스크 윈도우")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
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

    private func delete(at indexSet: IndexSet) {
        for index in indexSet {
            let rule = rules[index]
            // 지운 자동 시간대는 기억해 두고 다시 자동 추가하지 않는다
            if rule.isAdaptive {
                DismissedWindows.dismiss(hour: rule.hour)
            }
            context.delete(rule)
        }
        saveAndReschedule()
    }

    private func saveAndReschedule() {
        try? context.save()
        notificationManager.reschedule(rules: rules.map { $0 })
    }
}
