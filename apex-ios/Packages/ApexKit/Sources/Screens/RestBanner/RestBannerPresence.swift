import Foundation
import OSLog
import ScreenModels
import UserNotifications

/// The rest-over banner's plug into `WorkoutPresence` (issue 153, 1c): one local notification, scheduled at the
/// rest's end when a rest starts and taken away (pending or delivered) when it changes, is skipped, or the workout
/// ends. Never while the app is open: as the centre's delegate it shows nothing in front. The permission is asked
/// once, the first time a rest starts (the lead's default); the system asks only while it is undecided. Not marked
/// time-sensitive, which needs a capability. This folder is the only place that names UserNotifications
/// (scripts/gateways.txt).
public final class RestBannerPresence: NSObject, WorkoutPresence, UNUserNotificationCenterDelegate {
    /// One identifier: a new rest's banner replaces the last, so there is never more than one.
    private nonisolated static let identifier = "rest-over"

    private let queue: PlugQueue<RestOverNotice?>

    /// The system's notification centre is one per app, and not Sendable: it is reached where it is used.
    override public init() {
        queue = PlugQueue { asked in
            if case .show(let notice) = asked { return await Self.replace(with: notice) }
            return await Self.replace(with: nil)
        }
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    public func show(_ glance: WorkoutGlance) { queue.ask(.show(RestOverNotice(glance))) }

    public func end() { queue.ask(.end) }

    /// Takes the last banner away, then schedules `notice` when its moment is still ahead. False when it could not
    /// be scheduled, so the next read asks again.
    @concurrent private static func replace(with notice: RestOverNotice?) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        guard let notice, notice.firesAt.timeIntervalSinceNow > 0 else { return true }
        do {
            // Asked once, the first time a rest starts: the system asks only while it is undecided.
            if await center.notificationSettings().authorizationStatus == .notDetermined {
                _ = try await center.requestAuthorization(options: [.alert, .sound])
            }
            let wait = notice.firesAt.timeIntervalSinceNow
            guard wait > 0 else { return true }
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            return true
        } catch {
            Logger(subsystem: "com.cadre.apex", category: "Screens").error(
                "The rest-over banner was not scheduled: \(String(describing: error), privacy: .public)")
            return false
        }
    }

    /// Never while the app is open (Ben, 2026-12-01): in front, the rest-over banner shows nothing. Any other is
    /// shown as the system would.
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        notification.request.identifier == Self.identifier ? [] : [.banner, .list, .sound]
    }
}
