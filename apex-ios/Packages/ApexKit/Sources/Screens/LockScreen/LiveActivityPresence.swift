import ActivityKit
import Foundation
import OSLog
import ScreenModels

/// The lock-screen card's plug into `WorkoutPresence`: starts the workout's Live Activity, updates it, ends it. The
/// card is told the rest's end as its stale date, so it can say "Rest over" with the app asleep (not confirmed
/// until the phone: decision 1). A card left from an earlier launch is the one updated, and ended when no workout
/// runs.
public final class LiveActivityPresence: WorkoutPresence {
    /// The glance the card shows: one it already shows changes nothing.
    private var shown: WorkoutGlance?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "Screens")

    public init() {}

    public func show(_ glance: WorkoutGlance) {
        guard glance != shown else { return }
        let content = ActivityContent(state: glance, staleDate: glance.restEndsAt)
        if !Activity<WorkoutActivity>.activities.isEmpty {
            shown = glance
            Task { await Self.update(content) }
            return
        }
        // Started only with the app in front (Apple: a request from the background fails): every show is a read
        // the app made while open, and one refused here is tried again at the next.
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(attributes: WorkoutActivity(), content: content)
            shown = glance
        } catch {
            logger.error("The lock-screen card did not start: \(String(describing: error), privacy: .public)")
        }
    }

    public func end() {
        shown = nil
        guard !Activity<WorkoutActivity>.activities.isEmpty else { return }
        Task { await Self.endAll() }
    }

    // Off the main actor: an `Activity` is not Sendable, so each is found and changed where it is used.
    @concurrent private static func update(_ content: ActivityContent<WorkoutGlance>) async {
        for activity in Activity<WorkoutActivity>.activities {
            await activity.update(content)
        }
    }

    /// Ended at once: the workout is over (Apple: "Always end a Live Activity immediately when the task or event
    /// ends").
    @concurrent private static func endAll() async {
        for activity in Activity<WorkoutActivity>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
