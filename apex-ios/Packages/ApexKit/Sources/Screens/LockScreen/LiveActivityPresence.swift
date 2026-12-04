import ActivityKit
import Foundation
import OSLog
import ScreenModels

/// The lock-screen card's plug into `WorkoutPresence`: starts the workout's Live Activity, updates it, ends it. The
/// card is told the rest's end as its stale date, so it can say "Rest over" with the app asleep (not confirmed
/// until the phone: decision 1). A card left from an earlier launch is the one updated, and ended when no workout
/// runs.
///
/// Every change goes through a `PlugQueue`: in order, once, and a start the system refuses is asked again at the
/// next read.
public final class LiveActivityPresence: WorkoutPresence {
    private let queue: PlugQueue<WorkoutGlance>

    public init() {
        queue = PlugQueue { await Self.apply($0) }
    }

    public func show(_ glance: WorkoutGlance) { queue.ask(.show(glance)) }

    public func end() { queue.ask(.end) }

    public func settled() async { await queue.settled() }

    // Off the main actor: an `Activity` is not Sendable, so each is found and changed where it is used.
    /// Applies a change. False when a card should be there and none could be started.
    @concurrent private static func apply(_ change: PlugQueue<WorkoutGlance>.Asked) async -> Bool {
        let all = Activity<WorkoutActivity>.activities
        switch change {
        case .end:
            // Ended at once: the workout is over (Apple: "Always end a Live Activity immediately when the task or
            // event ends").
            for activity in all { await activity.end(nil, dismissalPolicy: .immediate) }
            return true
        case .show(let glance):
            let content = ActivityContent(state: glance, staleDate: glance.restEndsAt)
            // One the system ended (its eight hours) or he dismissed is listed a while longer: it is no card.
            let showing = all.filter { $0.activityState == .active || $0.activityState == .stale }
            guard showing.isEmpty else {
                for activity in showing { await activity.update(content) }
                return true
            }
            // Apple: a request is refused unless the app is in front. A show while it is not (the card's Log set ran
            // in the background) is refused and asked again at the next read.
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
            do {
                _ = try Activity.request(attributes: WorkoutActivity(), content: content)
                return true
            } catch {
                Logger(subsystem: "com.cadre.apex", category: "Screens").error(
                    "The lock-screen card did not start: \(String(describing: error), privacy: .public)")
                return false
            }
        }
    }
}
