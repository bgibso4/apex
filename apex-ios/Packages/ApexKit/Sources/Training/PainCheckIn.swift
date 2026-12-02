import Foundation

/// The next-day pain check-in's question about a workout: the latest finished workout of any run (by its start,
/// then its id), its run's program, and the pain Ben gave it, if he has. What he answered, never what follows from
/// it. Design: home-decisions turns 21 and 22 ("How's the pain today?" 0 to 10, due 18 to 48 h after, program-
/// independent).
public struct PainCheckIn: Equatable, Sendable {
    public let workout: WorkoutRecord
    /// The program of the run it was done in: what names its session.
    public let programID: Program.ID
    /// 0 (none) to 10 (worst). Nil until he answers.
    public let pain: Int?

    /// The answer's scale: 0, none, to 10, the worst (turn 21: "0 to 10"). The migration's `CHECK` writes it out
    /// too: a merged migration never changes, so a new scale is a new migration.
    public static let scale = 0...10

    /// When it is asked, from the workout's end: from 18 h, until 48 h (turn 21).
    public static let opens: TimeInterval = 18 * 3600
    public static let closes: TimeInterval = 48 * 3600

    public init(workout: WorkoutRecord, programID: Program.ID, pain: Int?) {
        self.workout = workout
        self.programID = programID
        self.pain = pain
    }

    /// Whether it is asked at `moment`: unanswered, and from 18 h after the workout finished until 48 h. A workout
    /// still in progress is never asked about.
    public func isDue(at moment: Date) -> Bool {
        guard pain == nil, let finished = workout.finishedAt else { return false }
        let since = moment.timeIntervalSince(finished)
        return since >= Self.opens && since < Self.closes
    }
}
