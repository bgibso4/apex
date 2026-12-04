import Foundation

/// The notice of one kind on its way to the gateway: each ask replaces the last (none takes it away), in order and
/// once (`PlugQueue`). The workout's notices (`NoticePresence`) and the check-in's reminder (Home) each keep one.
final class NoticeQueue {
    private let queue: PlugQueue<Notice?>

    init(_ kind: Notice.Kind, notifications: any Notifications) {
        queue = PlugQueue { asked in
            if case .show(let notice) = asked { return await notifications.replace(kind, with: notice) }
            return await notifications.replace(kind, with: nil)
        }
    }

    /// The notice of its kind is now `notice`, or none.
    func ask(_ notice: Notice?) { queue.ask(.show(notice)) }

    // periphery:ignore - awaited by the Mac tests, which check what reached the gateway
    /// Waits for every change asked so far.
    func settled() async { await queue.settled() }
}
