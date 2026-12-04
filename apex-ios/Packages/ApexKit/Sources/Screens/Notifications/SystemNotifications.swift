import ScreenModels
import UserNotifications

/// iOS's notification permission (`NotificationPermissions`): Apple's own prompt, asked for alerts and sounds, the
/// rest-over banner's. The system shows the prompt only while undecided, so asking again after a decline changes
/// nothing. This folder is the only place that names UserNotifications (scripts/gateways.txt).
public nonisolated struct SystemNotifications: NotificationPermissions {
    public init() {}

    public func permission() async -> NotificationPermission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .undecided
        case .authorized, .provisional, .ephemeral: .allowed
        case .denied: .declined
        @unknown default: .declined
        }
    }

    public func ask() async -> NotificationPermission {
        // try?: a request that fails (the system could not ask) is read back as the answer that stands.
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        return await permission()
    }
}
