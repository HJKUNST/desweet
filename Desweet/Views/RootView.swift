import SwiftUI

struct RootView: View {
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var timerState: DelayTimerState
    @State private var showTimer = false
    @State private var showConsumedSheet = false

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("홈", systemImage: "house") }

            HistoryView()
                .tabItem { Label("기록", systemImage: "list.bullet.rectangle") }

            SettingsView()
                .tabItem { Label("모니터링", systemImage: "gearshape") }
        }
        // 타이머가 살아 있으면(진행 중 또는 재확인 대기) 자동으로 타이머 화면 노출
        .onAppear { showTimer = timerState.isRunning || timerState.needsCheckIn }
        .onChange(of: timerState.endDate) { _, newValue in
            showTimer = newValue != nil
        }
        .fullScreenCover(isPresented: $showTimer) {
            DelayTimerView()
        }
        // 알림 액션 "먹었음" → 섭취 로그 시트 딥링크
        .onChange(of: notificationManager.pendingConsumedLog) { _, pending in
            if pending { showConsumedSheet = true }
        }
        .sheet(isPresented: $showConsumedSheet, onDismiss: {
            notificationManager.pendingConsumedLog = false
        }) {
            ConsumedLogSheet(category: nil)
        }
    }
}
