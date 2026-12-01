import Foundation

/// The banner when a rest ends with the app not open (Ben, 2026-12-01, issue 153, 1c): "Rest over", and the next set
/// under it ("Back Squat · set 3 · 245 lb × 8"), at the rest's end. One per rest: a rest skipped, a set logged with
/// none, Finish and Discard take it away. Never while the app is open: the plug's to hold.
public nonisolated struct RestOverNotice: Equatable, Sendable {
    public let title = "Rest over"
    public let body: String
    /// When it comes: the rest's end.
    public let firesAt: Date

    /// The banner of a glance: none without a rest, or with no set left.
    public init?(_ glance: WorkoutGlance) {
        guard let firesAt = glance.restEndsAt, let exercise = glance.exercise else { return nil }
        self.firesAt = firesAt
        body = "\(exercise.name) · set \(exercise.set) · \(exercise.words)"
    }
}
