import Foundation

/// A notification of the workout in progress, as a plug into `WorkoutPresence`: each glance asks for its notice
/// (none takes the last away), the workout's end takes it away, through the notifications' gateway and a
/// `PlugQueue` (in order, once, a refusal asked again at the next read). The rest-over banner (issue 153, 1c) and
/// the two-hour alert (issue 283) are each one.
public final class NoticePresence: WorkoutPresence {
    private let queue: PlugQueue<Notice?>

    /// `notice` is the glance's notice of `kind`, nil for none.
    public init(
        _ kind: Notice.Kind, notifications: any Notifications, notice: @escaping (WorkoutGlance) -> Notice?
    ) {
        self.notice = notice
        queue = PlugQueue { asked in
            if case .show(let notice) = asked { return await notifications.replace(kind, with: notice) }
            return await notifications.replace(kind, with: nil)
        }
    }

    /// The banner when a rest ends.
    public static func restOver(_ notifications: any Notifications) -> NoticePresence {
        NoticePresence(.restOver, notifications: notifications) { Notice(restOver: $0) }
    }

    /// The alert when a workout has been open two hours.
    public static func longWorkout(_ notifications: any Notifications) -> NoticePresence {
        NoticePresence(.longWorkout, notifications: notifications) { Notice(longWorkout: $0) }
    }

    public func show(_ glance: WorkoutGlance) { queue.ask(.show(notice(glance))) }

    public func end() { queue.ask(.end) }

    // periphery:ignore - awaited by the Mac tests, which check what reached the gateway
    /// Waits for every change asked so far.
    public func settled() async { await queue.settled() }

    private let notice: (WorkoutGlance) -> Notice?
}
