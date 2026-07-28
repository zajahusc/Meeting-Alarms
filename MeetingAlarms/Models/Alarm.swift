import Foundation
import SwiftData

// MARK: - Supporting Types

enum AlarmSource: String, Codable, CaseIterable {
    case synced = "Synced"
    case custom = "Custom"
}

enum SoundSource: String, Codable, CaseIterable {
    case bundled = "Bundled"
    case musicLibrary = "Music Library"
}

enum TimeZoneMode: Codable, Equatable, Hashable {
    case local
    case locked(identifier: String)

    var displayName: String {
        switch self {
        case .local:
            return "Local Time"
        case .locked(let identifier):
            return TimeZone(identifier: identifier)?.abbreviation() ?? identifier
        }
    }

    var timeZone: TimeZone {
        switch self {
        case .local:
            return .current
        case .locked(let identifier):
            return TimeZone(identifier: identifier) ?? .current
        }
    }
}

enum RepeatType: String, Codable, CaseIterable {
    case never = "Never"
    case hourly = "Hourly"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
}

struct RepeatPattern: Codable, Equatable {
    var type: RepeatType = .never
    var interval: Int = 1
    var daysOfWeek: Set<Int> = []    // 1=Sun, 2=Mon, ... 7=Sat
    var dayOfMonth: Int?

    var description: String {
        switch type {
        case .never:
            return "One time"
        case .hourly:
            return interval == 1 ? "Every hour" : "Every \(interval) hours"
        case .daily:
            return interval == 1 ? "Every day" : "Every \(interval) days"
        case .weekly:
            if !daysOfWeek.isEmpty {
                let dayNames = ["", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
                let days = daysOfWeek.sorted().compactMap { $0 > 0 && $0 < 8 ? dayNames[$0] : nil }
                return days.joined(separator: ", ")
            }
            return interval == 1 ? "Every week" : "Every \(interval) weeks"
        case .monthly:
            if let day = dayOfMonth {
                return "Monthly on the \(ordinal(day))"
            }
            return interval == 1 ? "Every month" : "Every \(interval) months"
        }
    }

    private func ordinal(_ n: Int) -> String {
        let ones = n % 10
        let tens = n % 100
        let suffix: String
        if tens >= 11 && tens <= 13 { suffix = "th" }
        else if ones == 1 { suffix = "st" }
        else if ones == 2 { suffix = "nd" }
        else if ones == 3 { suffix = "rd" }
        else { suffix = "th" }
        return "\(n)\(suffix)"
    }
}

// MARK: - Alarm Model

@Model
final class Alarm {
    var id: UUID
    var title: String
    var fireDate: Date
    var isEnabled: Bool
    var createdAt: Date

    // Sound
    var soundName: String
    var soundSourceRaw: String
    var musicPersistentID: String?

    // Source
    var sourceRaw: String

    // Time Zone
    var isTimeZoneLocked: Bool
    var lockedTimeZoneID: String?

    // Repeat pattern stored as JSON
    var repeatPatternData: Data?

    // Calendar sync info
    var calendarEventID: String?
    var calendarName: String?
    var calendarColorHex: String?

    // Lead time: 0 = at event time, 1-30 = minutes before
    var leadTimeMinutes: Int

    init(
        title: String,
        fireDate: Date,
        isEnabled: Bool = true,
        soundName: String = "Reflection",
        soundSource: SoundSource = .bundled,
        musicPersistentID: String? = nil,
        source: AlarmSource = .custom,
        timeZoneMode: TimeZoneMode = .local,
        repeatPattern: RepeatPattern? = nil,
        calendarEventID: String? = nil,
        calendarName: String? = nil,
        calendarColorHex: String? = nil,
        leadTimeMinutes: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.fireDate = fireDate
        self.isEnabled = isEnabled
        self.createdAt = Date()
        self.soundName = soundName
        self.soundSourceRaw = soundSource.rawValue
        self.musicPersistentID = musicPersistentID
        self.sourceRaw = source.rawValue

        switch timeZoneMode {
        case .local:
            self.isTimeZoneLocked = false
            self.lockedTimeZoneID = nil
        case .locked(let id):
            self.isTimeZoneLocked = true
            self.lockedTimeZoneID = id
        }

        self.repeatPatternData = {
            guard let pattern = repeatPattern else { return nil }
            return try? JSONEncoder().encode(pattern)
        }()

        self.calendarEventID = calendarEventID
        self.calendarName = calendarName
        self.calendarColorHex = calendarColorHex
        self.leadTimeMinutes = leadTimeMinutes
    }

    // MARK: - Computed Properties

    var source: AlarmSource {
        get { AlarmSource(rawValue: sourceRaw) ?? .custom }
        set { sourceRaw = newValue.rawValue }
    }

    var soundSource: SoundSource {
        get { SoundSource(rawValue: soundSourceRaw) ?? .bundled }
        set { soundSourceRaw = newValue.rawValue }
    }

    var timeZoneMode: TimeZoneMode {
        get {
            if isTimeZoneLocked, let tzID = lockedTimeZoneID {
                return .locked(identifier: tzID)
            }
            return .local
        }
        set {
            switch newValue {
            case .local:
                isTimeZoneLocked = false
                lockedTimeZoneID = nil
            case .locked(let id):
                isTimeZoneLocked = true
                lockedTimeZoneID = id
            }
        }
    }

    var repeatPattern: RepeatPattern? {
        get {
            guard let data = repeatPatternData else { return nil }
            return try? JSONDecoder().decode(RepeatPattern.self, from: data)
        }
        set {
            repeatPatternData = {
                guard let pattern = newValue else { return nil }
                return try? JSONEncoder().encode(pattern)
            }()
        }
    }

    var isSynced: Bool { source == .synced }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        if isTimeZoneLocked, let tzID = lockedTimeZoneID {
            formatter.timeZone = TimeZone(identifier: tzID)
        }
        return formatter.string(from: fireDate)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        if isTimeZoneLocked, let tzID = lockedTimeZoneID {
            formatter.timeZone = TimeZone(identifier: tzID)
        }
        return formatter.string(from: fireDate)
    }
}
