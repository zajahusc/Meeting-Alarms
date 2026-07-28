import Foundation
import SwiftData
import EventKit
import UserNotifications

@Observable
class AlarmScheduler {
    private let notificationManager = NotificationManager.shared

    /// Sync calendar events into Alarm objects and schedule notifications
    func syncCalendarEvents(
        events: [EKEvent],
        calendarManager: CalendarManager,
        modelContext: ModelContext
    ) {
        // Fetch existing synced alarms
        let descriptor = FetchDescriptor<Alarm>(
            predicate: #Predicate { $0.sourceRaw == "Synced" }
        )
        let existingAlarms = (try? modelContext.fetch(descriptor)) ?? []
        let existingByEventID = Dictionary(
            uniqueKeysWithValues: existingAlarms.compactMap { alarm in
                alarm.calendarEventID.map { ($0, alarm) }
            }
        )

        let currentEventIDs = Set(events.map { $0.eventIdentifier })

        // Remove alarms for events that no longer exist
        for alarm in existingAlarms {
            guard let eventID = alarm.calendarEventID else { continue }
            if !currentEventIDs.contains(eventID) {
                notificationManager.cancelNotification(for: alarm.id)
                modelContext.delete(alarm)
            }
        }

        // Add or update alarms for current events
        for event in events {
            guard let eventID = event.eventIdentifier else { continue }

            // Skip all-day events (no specific start time)
            if event.isAllDay { continue }

            // Skip events in the past
            if event.startDate < Date() { continue }

            if let existing = existingByEventID[eventID] {
                // Update
                existing.title = event.title ?? "Calendar Event"
                existing.fireDate = event.startDate
                existing.calendarName = event.calendar.title
                existing.calendarColorHex = calendarManager.hexColor(for: event.calendar)

                if existing.isEnabled {
                    notificationManager.cancelNotification(for: existing.id)
                    notificationManager.scheduleAlarmNotification(for: existing)
                }
            } else {
                // Create new synced alarm with default lead time from Settings
                let defaultLeadTime = UserDefaults.standard.integer(forKey: "defaultLeadTimeMinutes")
                let alarm = Alarm(
                    title: event.title ?? "Calendar Event",
                    fireDate: event.startDate,
                    source: .synced,
                    calendarEventID: eventID,
                    calendarName: event.calendar.title,
                    calendarColorHex: calendarManager.hexColor(for: event.calendar),
                    leadTimeMinutes: defaultLeadTime
                )
                modelContext.insert(alarm)
                notificationManager.scheduleAlarmNotification(for: alarm)
            }
        }

        try? modelContext.save()
    }

    /// Reschedule all enabled alarms (e.g., after app launch)
    func rescheduleAllAlarms(modelContext: ModelContext) {
        notificationManager.cancelAllNotifications()

        let descriptor = FetchDescriptor<Alarm>(
            predicate: #Predicate { $0.isEnabled == true }
        )
        let alarms = (try? modelContext.fetch(descriptor)) ?? []

        for alarm in alarms {
            // Skip past one-time alarms
            if alarm.repeatPattern == nil || alarm.repeatPattern?.type == .never {
                if alarm.fireDate < Date() { continue }
            }
            notificationManager.scheduleAlarmNotification(for: alarm)
        }
    }

    private func hexColor(for calendar: EKCalendar) -> String {
        guard let cgColor = calendar.cgColor,
              let components = cgColor.components,
              components.count >= 3 else {
            return "#007AFF"
        }
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
