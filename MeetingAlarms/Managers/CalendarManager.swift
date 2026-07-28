import Foundation
import EventKit

@Observable
class CalendarManager {
    let eventStore = EKEventStore()
    var calendars: [EKCalendar] = []
    var authorizationStatus: EKAuthorizationStatus = .notDetermined

    init() {
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
    }

    @MainActor
    func requestAccess() async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            authorizationStatus = EKEventStore.authorizationStatus(for: .event)
            if granted {
                loadCalendars()
            }
            return granted
        } catch {
            print("Calendar access error: \(error)")
            return false
        }
    }

    func loadCalendars() {
        calendars = eventStore.calendars(for: .event)
    }

    func calendarsByAccount() -> [(account: String, calendars: [EKCalendar])] {
        let grouped = Dictionary(grouping: calendars) { $0.source.title }
        return grouped
            .map { (account: $0.key, calendars: $0.value.sorted { $0.title < $1.title }) }
            .sorted { $0.account < $1.account }
    }

    func fetchEvents(for calendarIdentifiers: [String], days: Int = 7) -> [EKEvent] {
        let selectedCalendars = calendars.filter { calendarIdentifiers.contains($0.calendarIdentifier) }
        guard !selectedCalendars.isEmpty else { return [] }

        let startDate = Date()
        guard let endDate = Calendar.current.date(byAdding: .day, value: days, to: startDate) else {
            return []
        }

        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: selectedCalendars)
        return eventStore.events(matching: predicate)
    }

    func hexColor(for calendar: EKCalendar) -> String {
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
