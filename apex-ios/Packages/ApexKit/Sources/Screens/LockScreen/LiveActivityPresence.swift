import ActivityKit
import Foundation
import OSLog
import ScreenModels

/// The lock-screen card's plug into `WorkoutPresence`: starts the workout's Live Activity, updates it, ends it. The
/// card is told the rest's end as its stale date, so it can say "Rest over" with the app asleep (not confirmed
/// until the phone: decision 1). A card left from an earlier launch is the one updated, and ended when no workout
/// runs.
///
/// Every change goes through one chain, in the order it was asked: two reads close together, or Discard then
/// Start, never reach ActivityKit the other way round. A start the system refuses is tried again at the next read.
public final class LiveActivityPresence: WorkoutPresence {
    private enum Change: Sendable {
        case show(WorkoutGlance)
        case end
    }

    /// The glance last asked for: one it already shows changes nothing.
    private var shown: WorkoutGlance?
    /// The end was asked for and nothing shown since: a read with no workout changes nothing.
    private var isEnded = false
    /// The change in flight: the next waits for it.
    private var chain: Task<Void, Never>?

    public init() {}

    public func show(_ glance: WorkoutGlance) {
        guard glance != shown else { return }
        shown = glance
        isEnded = false
        enqueue(.show(glance))
    }

    public func end() {
        guard !isEnded else { return }
        shown = nil
        isEnded = true
        enqueue(.end)
    }

    private func enqueue(_ change: Change) {
        let previous = chain
        chain = Task { [weak self] in
            await previous?.value
            let applied = await Self.apply(change)
            // Refused (the app not yet in front, Live Activities off): forgotten, so the next read asks again.
            if !applied, case .show(let glance) = change, self?.shown == glance { self?.shown = nil }
        }
    }

    // Off the main actor: an `Activity` is not Sendable, so each is found and changed where it is used.
    /// Applies a change. False when a card should be there and none could be started.
    @concurrent private static func apply(_ change: Change) async -> Bool {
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
            // Apple: a request is refused unless the app is in front. Every show is a read made while it is open.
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
