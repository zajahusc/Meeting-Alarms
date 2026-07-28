import SwiftUI
import SwiftData
import EventKit

struct CalendarSelectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var syncedCalendars: [SyncedCalendar]

    var calendarManager: CalendarManager
    var alarmScheduler: AlarmScheduler

    var body: some View {
        Group {
            if calendarManager.authorizationStatus != .fullAccess {
                ContentUnavailableView(
                    "Calendar Access Required",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text("Grant calendar access in Settings to sync events as alarms.")
                )
            } else if calendarManager.calendars.isEmpty {
                ContentUnavailableView(
                    "No Calendars Found",
                    systemImage: "calendar",
                    description: Text("No calendars are available on this device.")
                )
            } else {
                List {
                    ForEach(calendarManager.calendarsByAccount(), id: \.account) { group in
                        Section(group.account) {
                            ForEach(group.calendars, id: \.calendarIdentifier) { calendar in
                                CalendarRow(
                                    calendar: calendar,
                                    colorHex: calendarManager.hexColor(for: calendar),
                                    isEnabled: isCalendarEnabled(calendar),
                                    onToggle: { enabled in
                                        toggleCalendar(calendar, enabled: enabled)
                                    }
                                )
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Calendars")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    performSync()
                } label: {
                    Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                }
            }
        }
        .refreshable {
            calendarManager.loadCalendars()
            performSync()
        }
    }

    private func isCalendarEnabled(_ calendar: EKCalendar) -> Bool {
        syncedCalendars.contains {
            $0.calendarIdentifier == calendar.calendarIdentifier && $0.isEnabled
        }
    }

    private func toggleCalendar(_ calendar: EKCalendar, enabled: Bool) {
        if let existing = syncedCalendars.first(where: {
            $0.calendarIdentifier == calendar.calendarIdentifier
        }) {
            existing.isEnabled = enabled
        } else if enabled {
            let synced = SyncedCalendar(
                calendarIdentifier: calendar.calendarIdentifier,
                title: calendar.title,
                accountName: calendar.source.title,
                colorHex: calendarManager.hexColor(for: calendar),
                isEnabled: true
            )
            modelContext.insert(synced)
        }

        if enabled {
            performSync()
        }
    }

    private func performSync() {
        let enabledIDs = syncedCalendars
            .filter(\.isEnabled)
            .map(\.calendarIdentifier)
        guard !enabledIDs.isEmpty else { return }

        let events = calendarManager.fetchEvents(for: enabledIDs)
        alarmScheduler.syncCalendarEvents(
            events: events,
            calendarManager: calendarManager,
            modelContext: modelContext
        )
    }
}

// MARK: - Calendar Row

struct CalendarRow: View {
    let calendar: EKCalendar
    let colorHex: String
    let isEnabled: Bool
    var onToggle: (Bool) -> Void

    var body: some View {
        HStack {
            Circle()
                .fill(Color(hex: colorHex))
                .frame(width: 12, height: 12)

            Text(calendar.title)

            Spacer()

            Toggle("", isOn: Binding(
                get: { isEnabled },
                set: { onToggle($0) }
            ))
            .labelsHidden()
        }
    }
}
