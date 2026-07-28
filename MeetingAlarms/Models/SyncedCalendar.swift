import Foundation
import SwiftData

@Model
final class SyncedCalendar {
    var id: UUID
    var calendarIdentifier: String
    var title: String
    var accountName: String
    var colorHex: String
    var isEnabled: Bool

    init(
        calendarIdentifier: String,
        title: String,
        accountName: String,
        colorHex: String,
        isEnabled: Bool = true
    ) {
        self.id = UUID()
        self.calendarIdentifier = calendarIdentifier
        self.title = title
        self.accountName = accountName
        self.colorHex = colorHex
        self.isEnabled = isEnabled
    }
}
