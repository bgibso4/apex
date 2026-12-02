import Foundation

/// A finished workout as Edit session leaves it, saved in one write (`SessionDetailStorage.saveWorkout`): when it
/// started and finished, and the sets logged, ratings and protocols ticked it holds from then on. A set it does not
/// hold is removed; a set new to it carries its own moment (a set added in edit is logged at the workout's end).
public struct SessionEdit: Equatable, Sendable {
    public var startedAt: Date
    public var finishedAt: Date
    /// Every set logged, by exercise then number. A set not logged is not kept.
    public var sets: [LoggedSet]
    public var ratings: [Exercise.ID: Int]
    public var ticked: Set<ProtocolTick>
    /// The notes it holds: one it does not hold is removed, so a note emptied, or an exercise's removed with it,
    /// goes.
    public var notes: WorkoutNotes

    public init(
        startedAt: Date,
        finishedAt: Date,
        sets: [LoggedSet],
        ratings: [Exercise.ID: Int],
        ticked: Set<ProtocolTick>,
        notes: WorkoutNotes = WorkoutNotes()
    ) {
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.sets = sets
        self.ratings = ratings
        self.ticked = ticked
        self.notes = notes
    }

    /// The workout as stored, unchanged: the edit a draft starts from.
    public init?(_ record: WorkoutRecord) {
        guard let finishedAt = record.finishedAt else { return nil }
        self.init(
            startedAt: record.startedAt,
            finishedAt: finishedAt,
            sets: record.sets.filter(\.isLogged),
            ratings: record.ratings,
            ticked: record.ticked,
            notes: record.notes
        )
    }
}
