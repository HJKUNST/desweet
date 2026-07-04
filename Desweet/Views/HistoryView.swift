import SwiftUI
import SwiftData

/// 기록 목록 — 갈망 이벤트와 스트릭 확인.
struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \CravingEvent.timestamp, order: .reverse) private var events: [CravingEvent]

    private var streak: Int {
        StreakCalculator.recordingStreak(logDates: events.map(\.timestamp))
    }

    private var resistanceRate: Double? {
        StreakCalculator.resistanceRate(outcomes: events.map(\.outcome))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        statBox(title: "기록 스트릭", value: "\(streak)일")
                        statBox(title: "참기 성공률",
                                value: resistanceRate.map { "\(Int($0 * 100))%" } ?? "—")
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section("당김 기록") {
                    if events.isEmpty {
                        Text("아직 기록이 없습니다")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(events) { event in
                        eventRow(event)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            context.delete(events[index])
                        }
                        try? context.save()
                        SharedStore.cravingLogDidChange()
                    }
                }
            }
            .navigationTitle("기록")
        }
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold())
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }

    private func eventRow(_ event: CravingEvent) -> some View {
        HStack {
            Image(systemName: event.category?.symbol ?? "questionmark.circle")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.category?.label ?? "미분류")
                    .font(.subheadline)
                Text(event.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            outcomeBadge(event.outcome)
        }
    }

    private func outcomeBadge(_ outcome: Outcome) -> some View {
        Text(outcome.label)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(badgeColor(outcome).opacity(0.15), in: Capsule())
            .foregroundStyle(badgeColor(outcome))
    }

    private func badgeColor(_ outcome: Outcome) -> Color {
        switch outcome {
        case .resisted: return .green
        case .delayedThenResisted: return .teal
        case .consumed: return .orange
        }
    }
}
