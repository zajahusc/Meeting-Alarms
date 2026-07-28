import SwiftUI
import SwiftData

struct AlarmListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Alarm.fireDate) private var alarms: [Alarm]
    @State private var showCreateAlarm = false
    @State private var alarmToEdit: Alarm?
    @State private var syncedExpanded = true
    @State private var customExpanded = true

    var calendarManager: CalendarManager
    var alarmScheduler: AlarmScheduler

    private var syncedAlarms: [Alarm] { alarms.filter { $0.source == .synced } }
    private var customAlarms: [Alarm] { alarms.filter { $0.source == .custom } }

    var body: some View {
        NavigationStack {
            Group {
                if alarms.isEmpty {
                    ContentUnavailableView(
                        "No Alarms",
                        systemImage: "alarm",
                        description: Text("Tap + to create a custom alarm, or go to Settings → Calendars to sync events.")
                    )
                } else {
                    List {
                        if !syncedAlarms.isEmpty {
                            Section(isExpanded: $syncedExpanded) {
                                ForEach(syncedAlarms) { alarm in
                                    AlarmRowView(alarm: alarm)
                                        .contentShape(Rectangle())
                                }
                                .onDelete(perform: deleteSyncedAlarms)
                            } header: {
                                sectionHeader(
                                    title: "Synced",
                                    count: syncedAlarms.count,
                                    icon: "calendar",
                                    isExpanded: $syncedExpanded
                                )
                            }
                        }

                        if !customAlarms.isEmpty {
                            Section(isExpanded: $customExpanded) {
                                ForEach(customAlarms) { alarm in
                                    AlarmRowView(alarm: alarm) { enabled in
                                        alarm.isEnabled = enabled
                                        if enabled {
                                            NotificationManager.shared.scheduleAlarmNotification(for: alarm)
                                        } else {
                                            NotificationManager.shared.cancelNotification(for: alarm.id)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        alarmToEdit = alarm
                                    }
                                }
                                .onDelete(perform: deleteCustomAlarms)
                            } header: {
                                sectionHeader(
                                    title: "Custom",
                                    count: customAlarms.count,
                                    icon: "alarm",
                                    isExpanded: $customExpanded
                                )
                            }
                        }
                    }
                    .listStyle(.sidebar)
                }
            }
            .navigationTitle("Alarms")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateAlarm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateAlarm) {
                CreateAlarmView()
            }
            .sheet(item: $alarmToEdit) { alarm in
                EditAlarmView(alarm: alarm)
            }
        }
    }

    private func sectionHeader(title: String, count: Int, icon: String, isExpanded: Binding<Bool>) -> some View {
        Button {
            withAnimation { isExpanded.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text("\(title) (\(count))")
            }
        }
    }

    private func deleteSyncedAlarms(at offsets: IndexSet) {
        for index in offsets {
            let alarm = syncedAlarms[index]
            NotificationManager.shared.cancelNotification(for: alarm.id)
            modelContext.delete(alarm)
        }
    }

    private func deleteCustomAlarms(at offsets: IndexSet) {
        for index in offsets {
            let alarm = customAlarms[index]
            NotificationManager.shared.cancelNotification(for: alarm.id)
            modelContext.delete(alarm)
        }
    }
}
