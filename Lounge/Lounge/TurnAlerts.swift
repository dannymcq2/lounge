import UIKit
import UserNotifications

extension Notification.Name {
    static let loungeDeviceToken = Notification.Name("lounge.deviceToken")
}

/// Receives the APNs device token. A tap on the alert opens this app; there is no notification-service extension.
final class LoungeAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        NotificationCenter.default.post(
            name: .loungeDeviceToken,
            object: nil,
            userInfo: ["token": token]
        )
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        // The simulator has no push token. The table still works.
    }
}

enum TurnAlerts {
    /// Ask for alerts once the player is in an online session, then register with APNs.
    static func registerForRemoteNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }
}
