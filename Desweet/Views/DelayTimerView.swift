import SwiftUI
import SwiftData

/// F3 딜레이 타이머 — 10분 카운트다운 + 대체 행동 카드 1장.
/// 종료 시 "아직 당기시나요?" 재확인으로 저항/섭취 분기 기록.
struct DelayTimerView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var timerState: DelayTimerState

    @State private var now = Date.now
    @State private var showConsumedSheet = false

    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var remaining: TimeInterval {
        max(0, timerState.endDate?.timeIntervalSince(now) ?? 0)
    }

    private var isFinished: Bool { remaining <= 0 }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            if isFinished {
                checkInView
            } else {
                countdownView
            }

            Spacer()
        }
        .padding()
        .onReceive(clock) { now = $0 }
        .sheet(isPresented: $showConsumedSheet, onDismiss: {
            timerState.finish()
            dismiss()
        }) {
            ConsumedLogSheet(category: timerState.category)
        }
        .interactiveDismissDisabled(!isFinished)
    }

    // MARK: - 카운트다운

    private var countdownView: some View {
        VStack(spacing: 32) {
            Text("결정을 잠깐 미뤄두는 중")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(timeString(remaining))
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())

            // 대체 행동 카드 — "각성"을 대체하는 행동
            VStack(spacing: 12) {
                Image(systemName: "lightbulb")
                    .font(.title)
                    .foregroundStyle(.yellow)
                Text("그동안 이건 어때요?")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(timerState.actionCard)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 20))

            Text("당기는 마음은 몇 분 안에 가라앉아요")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - 종료 재확인

    private var checkInView: some View {
        VStack(spacing: 24) {
            Text("10분이 지났습니다")
                .font(.title2.bold())
            Text("아직 당기시나요?")
                .font(.headline)
                .foregroundStyle(.secondary)

            Button {
                context.insert(CravingEvent(category: timerState.category,
                                            outcome: .delayedThenResisted))
                try? context.save()
                SharedStore.cravingLogDidChange()
                timerState.finish()
                dismiss()
            } label: {
                Label("아니오", systemImage: "checkmark.shield")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button {
                showConsumedSheet = true
            } label: {
                Label("먹을래요", systemImage: "fork.knife")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.bordered)
        }
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let total = Int(interval.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
