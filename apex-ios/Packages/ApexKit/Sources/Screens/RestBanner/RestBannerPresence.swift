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

    /// The banner last asked for: the same again changes nothing.
    private var scheduled: RestOverNotice?
    private var isEnded = false
    /// The change in flight: the next waits for it, so a banner taken away is never added back after.
    private var chain: Task<Void, Never>?

    /// The system's notification centre is one per app, and not Sendable: it is reached where it is used.
    override public init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    public func show(_ glance: WorkoutGlance) {
        let notice = RestOverNotice(glance)
        guard notice != scheduled || isEnded else { return }
        scheduled = notice
        isEnded = false
        enqueue(notice)
    }

    public func end() {
        guard !isEnded else { return }
        scheduled = nil
        isEnded = true
        enqueue(nil)
    }

    private func enqueue(_ notice: RestOverNotice?) {
        let previous = chain
        chain = Task {
            await previous?.value
            await Self.replace(with: notice)
        }
    }

    /// Takes the last banner away, then schedules `notice` when its moment is still ahead.
    @concurrent private static func replace(with notice: RestOverNotice?) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        guard let notice else { return }
        let logger = Logger(subsystem: "com.cadre.apex", category: "Screens")
        do {
            if await center.notificationSettings().authorizationStatus == .notDetermined {
                _ = try await center.requestAuthorization(options: [.alert, .sound])
            }
            let wait = notice.firesAt.timeIntervalSinceNow
            guard wait > 0 else { return }
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        } catch {
            logger.error("The rest-over banner was not scheduled: \(String(describing: error), privacy: .public)")
        }
    }

    /// Never while the app is open (Ben, 2026-12-01): in front, a banner that comes shows nothing.
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        []
    }
}
