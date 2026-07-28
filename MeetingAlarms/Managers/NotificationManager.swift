import Foundation
import UserNotifications

class NotificationManager {
    static let shared = NotificationManager()

    private init() {}

    func requestAuthorization() async -> Bool {
        do {
            // Note: For .criticalAlert (overrides Do Not Disturb), you must request
            // a special entitlement from Apple at:
            // https://developer.apple.com/contact/request/notifications-critical-alerts-entitlement/
            let options: UNAuthorizationOptions = [.alert, .sound, .badge]
            return try await UNUserNotificationCenter.current().requestAuthorization(options: options)
        } catch {
            print("Notification authorization error: \(error)")
            return false
        }
    }

    func scheduleAlarmNotification(for alarm: Alarm) {
        guard alarm.isEnabled else { return }

        // For weekly alarms with multiple days, schedule one notification per day
        if let pattern = alarm.repeatPattern,
           pattern.type == .weekly,
           pattern.daysOfWeek.count > 1 {
            scheduleMultiDayWeeklyNotifications(for: alarm, pattern: pattern)
            return
        }

        let content = makeContent(for: alarm)
        let trigger = makeTrigger(for: alarm)

        let request = UNNotificationRequest(
            identifier: alarm.id.uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error)")
            }
        }
    }

    func cancelNotification(for alarmID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [alarmID.uuidString]
        )
        // Also cancel any multi-day weekly sub-notifications
        let weekdayIDs = (0..<7).map { "\(alarmID.uuidString)_\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: weekdayIDs
        )
    }

    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func setupNotificationCategories() {
        let dismissAction = UNNotificationAction(
            identifier: "DISMISS_ALARM",
            title: "Dismiss",
            options: .destructive
        )

        let category = UNNotificationCategory(
            identifier: "ALARM",
            actions: [dismissAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    // MARK: - Private

    private func makeContent(for alarm: Alarm) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Meeting Alarms"
        content.body = alarm.title
        content.categoryIdentifier = "ALARM"
        content.userInfo = ["alarmID": alarm.id.uuidString]
        content.interruptionLevel = .timeSensitive

        // Use system ringtone copied to Library/Sounds/
        if alarm.soundSource == .bundled {
            // Ensure the ringtone is copied for notification use
            if let soundFileName = SoundManager.ensureNotificationSound(named: alarm.soundName) {
                content.sound = UNNotificationSound(
                    named: UNNotificationSoundName(rawValue: soundFileName)
                )
            } else {
                content.sound = .default
            }
        } else {
            content.sound = .default
        }

        return content
    }

    private func makeTrigger(for alarm: Alarm) -> UNNotificationTrigger {
        let cal = Calendar.current
        let adjustedDate = cal.date(
            byAdding: .minute,
            value: -alarm.leadTimeMinutes,
            to: alarm.fireDate
        ) ?? alarm.fireDate

        var dateComponents = cal.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: adjustedDate
        )

        // Time zone handling
        if alarm.isTimeZoneLocked, let tzID = alarm.lockedTimeZoneID {
            dateComponents.timeZone = TimeZone(identifier: tzID)
        }

        // Repeating alarms
        if let pattern = alarm.repeatPattern, pattern.type != .never {
            let repeating = makeRepeatingComponents(from: alarm, pattern: pattern)
            return UNCalendarNotificationTrigger(dateMatching: repeating, repeats: true)
        }

        return UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
    }

    private func makeRepeatingComponents(from alarm: Alarm, pattern: RepeatPattern) -> DateComponents {
        let cal = Calendar.current
        let adjustedDate = cal.date(
            byAdding: .minute,
            value: -alarm.leadTimeMinutes,
            to: alarm.fireDate
        ) ?? alarm.fireDate
        let hour = cal.component(.hour, from: adjustedDate)
        let minute = cal.component(.minute, from: adjustedDate)

        var components = DateComponents()

        if alarm.isTimeZoneLocked, let tzID = alarm.lockedTimeZoneID {
            components.timeZone = TimeZone(identifier: tzID)
        }

        switch pattern.type {
        case .never:
            break
        case .hourly:
            components.minute = minute
        case .daily:
            components.hour = hour
            components.minute = minute
        case .weekly:
            components.hour = hour
            components.minute = minute
            if let firstDay = pattern.daysOfWeek.sorted().first {
                components.weekday = firstDay
            }
        case .monthly:
            components.hour = hour
            components.minute = minute
            components.day = pattern.dayOfMonth ?? cal.component(.day, from: alarm.fireDate)
        }

        return components
    }

    private func scheduleMultiDayWeeklyNotifications(for alarm: Alarm, pattern: RepeatPattern) {
        let cal = Calendar.current
        let adjustedDate = cal.date(
            byAdding: .minute,
            value: -alarm.leadTimeMinutes,
            to: alarm.fireDate
        ) ?? alarm.fireDate
        let hour = cal.component(.hour, from: adjustedDate)
        let minute = cal.component(.minute, from: adjustedDate)

        let content = makeContent(for: alarm)

        for (index, weekday) in pattern.daysOfWeek.sorted().enumerated() {
            var components = DateComponents()
            components.weekday = weekday
            components.hour = hour
            components.minute = minute

            if alarm.isTimeZoneLocked, let tzID = alarm.lockedTimeZoneID {
                components.timeZone = TimeZone(identifier: tzID)
            }

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: "\(alarm.id.uuidString)_\(index)",
                content: content,
                trigger: trigger
            )

            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("Failed to schedule weekly notification: \(error)")
                }
            }
        }
    }
}
