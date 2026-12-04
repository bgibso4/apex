import Foundation
import OSLog
import ScreenModels
import UserNotifications

/// iOS's notifications (`Notifications`): Apple's permission, asked for alerts and sounds, and the notices scheduled
/// for when APEX is closed, one per kind (`Notice.Kind` is its identifier). Never while the app is open: as the
/// centre's delegate it shows nothing in front (Ben, 2026-12-01). A notice tapped is passed to `opened`, which the app
/// sets once it is made (the presences that schedule are made before it). Not marked
/// time-sensitive, which needs a capability. This folder is the only place that names UserNotifications
/// (scripts/gateways.txt).
public nonisolated final class SystemNotifications: NSObject, Notifications {
    /// Where a tapped notice opens.
    @MainActor public var opened: (Notice.Kind) -> Void = { _ in }

    /// The system's notification centre is one per app, and not Sendable: it is reached where it is used. Made on the
    /// main actor, where its delegate conformance is.
    @MainActor override public init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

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

    public func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [kind.rawValue])
        center.removeDeliveredNotifications(withIdentifiers: [kind.rawValue])
        guard let notice else { return true }
        let wait = notice.firesAt.timeIntervalSinceNow
        guard wait > 0 else { return true }
        let content = UNMutableNotificationContent()
        content.title = notice.title
        content.body = notice.body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: kind.rawValue, content: content, trigger: trigger))
            return true
        } catch {
            Logger(subsystem: "com.cadre.apex", category: "Screens").error(
                "\(kind.rawValue, privacy: .public) was not scheduled: \(String(describing: error), privacy: .public)")
            return false
        }
    }
}

/// The centre's delegate, on the main actor. The system calls these through Objective-C with a completion handler,
/// which UIKit requires back on the main thread: nonisolated, Swift's bridge ran them on the concurrency pool and
/// called the handler there, and UIKit's assertion closed the app on every tap (Ben, 2026-12-04). On the main actor,
/// the bridge calls it on the main thread (SnapshotTests/NotificationTapTests).
extension SystemNotifications: @MainActor UNUserNotificationCenterDelegate {
    /// Never while the app is open (Ben, 2026-12-01): in front, a notice shows nothing.
    @MainActor public func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        []
    }

    /// A notice tapped opens where it is about.
    @MainActor public func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard let kind = Notice.Kind(rawValue: response.notification.request.identifier) else { return }
        opened(kind)
    }
}
