import SwiftUI
import SwiftData

/// 홈 — 2탭 갈망 기록 (F2)과 오늘의 저항 카운트.
struct HomeView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var timerState: DelayTimerState

    @Query(sort: \CravingEvent.timestamp, order: .reverse) private var events: [CravingEvent]

    /// 1탭: 카테고리 선택 상태. 2탭: 결과 선택으로 완결.
    @State private var selectedCategory: CravingCategory?
    @State private var showConsumedSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statusCard
                    cravingLogSection
                }
                .padding()
            }
            .navigationTitle("Desweet")
            .sheet(isPresented: $showConsumedSheet, onDismiss: { selectedCategory = nil }) {
                ConsumedLogSheet(category: selectedCategory)
            }
        }
    }

    // MARK: - 상태 카드

    private var todayResistCount: Int {
        let start = Calendar.current.startOfDay(for: .now)
        return events.filter { $0.timestamp >= start && $0.outcome.isResistance }.count
    }

    private var streak: Int {
        StreakCalculator.recordingStreak(logDates: events.map(\.timestamp))
    }

    private var statusCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("오늘 참은 횟수")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(todayResistCount)회")
                    .font(.title2.bold())
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("기록 스트릭")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(streak)일")
                    .font(.title2.bold())
            }
        }
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 갈망 기록 (F2: 2탭 완결)

    private var cravingLogSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(selectedCategory == nil ? "지금 당기는 것은?" : "어떻게 할까요?")
                .font(.headline)

            if let category = selectedCategory {
                outcomeButtons(for: category)
            } else {
                categoryGrid
            }
        }
    }

    private var categoryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(CravingCategory.allCases) { category in
                Button {
                    selectedCategory = category
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: category.symbol)
                            .font(.title2)
                        Text(category.label)
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
                .buttonStyle(.bordered)
                // 다른 카드(cornerRadius 12~16)와 톤을 맞춘다 — 기본 보더 셰이프는 과하게 둥글다
                .buttonBorderShape(.roundedRectangle(radius: 12))
            }
        }
    }

    private func outcomeButtons(for category: CravingCategory) -> some View {
        VStack(spacing: 10) {
            HStack {
                Label(category.label, systemImage: category.symbol)
                    .font(.subheadline.bold())
                Spacer()
                Button("취소") { selectedCategory = nil }
                    .font(.subheadline)
            }

            Button {
                log(category: category, outcome: .resisted)
                selectedCategory = nil
            } label: {
                Label("참았어요", systemImage: "checkmark.shield")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button {
                timerState.start(category: category)
                NotificationManager.shared.scheduleTimerEndCheck(after: DelayTimerState.duration)
                selectedCategory = nil
            } label: {
                Label("10분 미루기", systemImage: "timer")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)

            Button {
                showConsumedSheet = true
            } label: {
                Label("먹었어요", systemImage: "fork.knife")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
    }

    private func log(category: CravingCategory?, outcome: Outcome) {
        context.insert(CravingEvent(category: category, outcome: outcome))
        try? context.save()
        SharedStore.cravingLogDidChange()
    }
}
