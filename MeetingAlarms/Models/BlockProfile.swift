import Foundation
import SwiftData
import FamilyControls

enum BlockScheduleType: String, Codable, CaseIterable {
    case always = "Always"
    case scheduled = "Scheduled"
}

@Model
final class BlockProfile {
    var id: UUID
    var name: String
    var isEnabled: Bool
    var appSelectionData: Data?
    var scheduleTypeRaw: String
    var scheduleDays: [Int] // 1=Sun, 2=Mon, ... 7=Sat; empty = every day
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var createdAt: Date

    var scheduleType: BlockScheduleType {
        get { BlockScheduleType(rawValue: scheduleTypeRaw) ?? .always }
        set { scheduleTypeRaw = newValue.rawValue }
    }

    var appSelection: FamilyActivitySelection {
        get {
            guard let data = appSelectionData else { return FamilyActivitySelection() }
            return (try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)) ?? FamilyActivitySelection()
        }
        set {
            appSelectionData = try? JSONEncoder().encode(newValue)
        }
    }

    var selectedAppCount: Int {
        let sel = appSelection
        return sel.applicationTokens.count + sel.categoryTokens.count
    }

    var scheduleDescription: String {
        switch scheduleType {
        case .always:
            return "Always active"
        case .scheduled:
            let dayNames = ["", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            let days: String
            if scheduleDays.isEmpty {
                days = "Every day"
            } else {
                days = scheduleDays.sorted()
                    .compactMap { $0 > 0 && $0 < 8 ? dayNames[$0] : nil }
                    .joined(separator: ", ")
            }
            let startStr = formatTime(hour: startHour, minute: startMinute)
            let endStr = formatTime(hour: endHour, minute: endMinute)
            return "\(days) · \(startStr) – \(endStr)"
        }
    }

    init(
        name: String,
        isEnabled: Bool = true,
        scheduleType: BlockScheduleType = .always,
        scheduleDays: [Int] = [],
        startHour: Int = 9,
        startMinute: Int = 0,
        endHour: Int = 17,
        endMinute: Int = 0
    ) {
        self.id = UUID()
        self.name = name
        self.isEnabled = isEnabled
        self.scheduleTypeRaw = scheduleType.rawValue
        self.scheduleDays = scheduleDays
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.createdAt = Date()
    }

    func isCurrentlyActive() -> Bool {
        guard isEnabled else { return false }

        switch scheduleType {
        case .always:
            return true
        case .scheduled:
            let now = Calendar.current.dateComponents([.hour, .minute, .weekday], from: Date())
            guard let hour = now.hour, let minute = now.minute, let weekday = now.weekday else { return false }

            if !scheduleDays.isEmpty && !scheduleDays.contains(weekday) {
                return false
            }

            let currentMinutes = hour * 60 + minute
            let startMinutes = startHour * 60 + self.startMinute
            let endMinutes = endHour * 60 + self.endMinute

            if startMinutes <= endMinutes {
                return currentMinutes >= startMinutes && currentMinutes < endMinutes
            } else {
                // Overnight range (e.g., 22:00 – 06:00)
                return currentMinutes >= startMinutes || currentMinutes < endMinutes
            }
        }
    }

    private func formatTime(hour: Int, minute: Int) -> String {
        let displayHour: Int
        let period: String
        if hour == 0 {
            displayHour = 12; period = "AM"
        } else if hour < 12 {
            displayHour = hour; period = "AM"
        } else if hour == 12 {
            displayHour = 12; period = "PM"
        } else {
            displayHour = hour - 12; period = "PM"
        }
        return String(format: "%d:%02d %@", displayHour, minute, period)
    }
}
