import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity
import Observation

@Observable
class ScreenTimeManager {
    private(set) var authorizationStatus: AuthorizationStatus = .notDetermined

    enum AuthorizationStatus {
        case notDetermined, approved, denied
    }

    private var stores: [String: ManagedSettingsStore] = [:]
    private let activityCenter = DeviceActivityCenter()

    static let appGroupID = "group.com.meetingalarms.app"
    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    init() {
        checkAuthorization()
    }

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorizationStatus = .approved
        } catch {
            authorizationStatus = .denied
        }
    }

    func checkAuthorization() {
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved:
            authorizationStatus = .approved
        case .denied:
            authorizationStatus = .denied
        case .notDetermined:
            authorizationStatus = .notDetermined
        @unknown default:
            authorizationStatus = .notDetermined
        }
    }

    private func store(for profileID: UUID) -> ManagedSettingsStore {
        let key = profileID.uuidString
        if let existing = stores[key] {
            return existing
        }
        let newStore = ManagedSettingsStore(named: .init(rawValue: key))
        stores[key] = newStore
        return newStore
    }

    func applyShield(for profile: BlockProfile) {
        guard authorizationStatus == .approved else { return }
        let selection = profile.appSelection
        let s = store(for: profile.id)

        s.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        s.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        s.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
        s.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
    }

    func removeShield(for profile: BlockProfile) {
        store(for: profile.id).clearAllSettings()
    }

    func reconcileAllProfiles(_ profiles: [BlockProfile]) {
        for profile in profiles {
            if profile.isCurrentlyActive() {
                applyShield(for: profile)
            } else {
                removeShield(for: profile)
            }
        }
        // Persist profile data and schedule monitoring for background operation
        persistProfiles(profiles)
        scheduleAllMonitoring(for: profiles)
    }

    // MARK: - Background Monitoring

    /// Persist block profile data to shared UserDefaults so the DeviceActivityMonitor extension can access it
    func persistProfiles(_ profiles: [BlockProfile]) {
        guard let defaults = Self.sharedDefaults else { return }

        var profilesDict: [[String: Any]] = []
        for profile in profiles where profile.isEnabled {
            var dict: [String: Any] = [
                "id": profile.id.uuidString,
                "scheduleDays": profile.scheduleDays,
                "scheduleType": profile.scheduleTypeRaw,
            ]
            if let data = profile.appSelectionData {
                dict["appSelectionData"] = data
            }
            profilesDict.append(dict)
        }

        defaults.set(profilesDict, forKey: "blockProfiles")
    }

    /// Schedule DeviceActivity monitoring for scheduled profiles so blocking works even when app is closed
    func scheduleAllMonitoring(for profiles: [BlockProfile]) {
        // Stop all existing monitoring first
        activityCenter.stopMonitoring()

        for profile in profiles {
            guard profile.isEnabled, profile.scheduleType == .scheduled else { continue }

            let activityName = DeviceActivityName(rawValue: profile.id.uuidString)

            var startComponents = DateComponents()
            startComponents.hour = profile.startHour
            startComponents.minute = profile.startMinute

            var endComponents = DateComponents()
            endComponents.hour = profile.endHour
            endComponents.minute = profile.endMinute

            let schedule = DeviceActivitySchedule(
                intervalStart: startComponents,
                intervalEnd: endComponents,
                repeats: true
            )

            do {
                try activityCenter.startMonitoring(activityName, during: schedule)
            } catch {
                print("Failed to schedule monitoring for \(profile.name): \(error)")
            }
        }
    }
}
