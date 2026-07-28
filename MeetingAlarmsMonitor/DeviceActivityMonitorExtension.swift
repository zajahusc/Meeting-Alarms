import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

class MeetingAlarmsMonitorExtension: DeviceActivityMonitor {

    private let appGroupID = "group.com.meetingalarms.app"

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    override func intervalDidStart(for activity: DeviceActivityName) {
        let profileID = activity.rawValue
        guard let profileData = loadProfileData(id: profileID) else { return }

        // Check day of week if specific days are set
        if !profileData.scheduleDays.isEmpty {
            let weekday = Calendar.current.component(.weekday, from: Date())
            if !profileData.scheduleDays.contains(weekday) {
                return
            }
        }

        let store = ManagedSettingsStore(named: .init(rawValue: profileID))
        let selection = profileData.appSelection

        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        let profileID = activity.rawValue
        let store = ManagedSettingsStore(named: .init(rawValue: profileID))
        store.clearAllSettings()
    }

    private func loadProfileData(id: String) -> ProfileData? {
        guard let defaults = sharedDefaults,
              let profiles = defaults.array(forKey: "blockProfiles") as? [[String: Any]] else {
            return nil
        }

        guard let dict = profiles.first(where: { $0["id"] as? String == id }) else {
            return nil
        }

        let scheduleDays = dict["scheduleDays"] as? [Int] ?? []
        let appSelectionData = dict["appSelectionData"] as? Data

        let appSelection: FamilyActivitySelection
        if let data = appSelectionData,
           let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            appSelection = decoded
        } else {
            appSelection = FamilyActivitySelection()
        }

        return ProfileData(scheduleDays: scheduleDays, appSelection: appSelection)
    }

    private struct ProfileData {
        let scheduleDays: [Int]
        let appSelection: FamilyActivitySelection
    }
}
