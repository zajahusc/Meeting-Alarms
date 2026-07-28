import UIKit
import UserNotifications
import BackgroundTasks

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationManager.shared.setupNotificationCategories()

        // Register background task for periodic calendar sync
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.meetingalarms.calendarSync",
            using: nil
        ) { task in
            self.handleCalendarSync(task: task as! BGAppRefreshTask)
        }

        return true
    }

    // MARK: - Foreground Notifications

    /// Called when a notification arrives while the app is in the foreground.
    /// Show the system banner and play the notification sound.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    /// Called when the user taps on a notification (app was in background/killed).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }

    // MARK: - Background Tasks

    func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: "com.meetingalarms.calendarSync")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    private func handleCalendarSync(task: BGAppRefreshTask) {
        // Schedule the next sync
        scheduleBackgroundSync()

        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        // Notify the app to perform sync
        NotificationCenter.default.post(name: .backgroundSyncRequested, object: nil)
        task.setTaskCompleted(success: true)
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let backgroundSyncRequested = Notification.Name("com.meetingalarms.backgroundSyncRequested")
}
