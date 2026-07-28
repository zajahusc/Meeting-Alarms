import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var calendarManager = CalendarManager()
    @State private var soundManager = SoundManager()
    @State private var alarmScheduler = AlarmScheduler()
    @State private var screenTimeManager = ScreenTimeManager()
    @State private var passcodeManager = PasscodeManager()
    @Query private var blockProfiles: [BlockProfile]

    private let reconciliationTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        TabView {
            AlarmListView(
                calendarManager: calendarManager,
                alarmScheduler: alarmScheduler
            )
            .tabItem {
                Label("Alarms", systemImage: "alarm.fill")
            }

            AppBlockingView(screenTimeManager: screenTimeManager, passcodeManager: passcodeManager)
                .tabItem {
                    Label("Blocking", systemImage: "shield.lefthalf.filled")
                }

            DumbPhoneView(screenTimeManager: screenTimeManager, passcodeManager: passcodeManager)
                .tabItem {
                    Label("Dumb Phone", systemImage: "iphone.slash")
                }

            SettingsView(
                soundManager: soundManager,
                calendarManager: calendarManager,
                alarmScheduler: alarmScheduler
            )
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .task {
            _ = await calendarManager.requestAccess()
            _ = await NotificationManager.shared.requestAuthorization()
            soundManager.configureAudioSession()
            SoundManager.prepareNotificationSounds()
            alarmScheduler.rescheduleAllAlarms(modelContext: modelContext)
            performCalendarSync()
            screenTimeManager.reconcileAllProfiles(blockProfiles)
        }
        .onReceive(NotificationCenter.default.publisher(for: .backgroundSyncRequested)) { _ in
            performCalendarSync()
        }
        .onReceive(reconciliationTimer) { _ in
            screenTimeManager.reconcileAllProfiles(blockProfiles)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                screenTimeManager.reconcileAllProfiles(blockProfiles)
            }
        }
    }

    private func performCalendarSync() {
        let descriptor = FetchDescriptor<SyncedCalendar>(
            predicate: #Predicate { $0.isEnabled == true }
        )
        let enabledCalendars = (try? modelContext.fetch(descriptor)) ?? []
        let enabledIDs = enabledCalendars.map(\.calendarIdentifier)

        guard !enabledIDs.isEmpty else { return }

        let events = calendarManager.fetchEvents(for: enabledIDs)
        alarmScheduler.syncCalendarEvents(
            events: events,
            calendarManager: calendarManager,
            modelContext: modelContext
        )
    }
}
