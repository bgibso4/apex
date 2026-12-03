/// A finished workout's numbers: what Workout complete's earned card and its PRs say, and what Session detail will
/// say of the same workout, from the same value (workout-notes, "Workout complete": "Its numbers must match what
/// Session detail then shows"). Design: APEX README, "Workout complete"; the live demo's numbers
/// (design/export/app/live.dc.html, `sumSetsDone`, `sumRpe`, `sumPr`).
public struct WorkoutSummary: Equatable, Sendable {
    /// An exercise that set a PR, and what kind.
    public struct Record: Equatable, Sendable {
        public let exercise: Exercise
        public let kind: PersonalRecord.Kind
        /// The record it beat (`PersonalRecord.beaten`).
        public let beaten: Double
    }

    /// An exercise with nothing logged, and why, if Ben said.
    public struct Skip: Equatable, Sendable {
        public let exercise: Exercise
        public let reason: SkipReason?

        public init(exercise: Exercise, reason: SkipReason?) {
            self.exercise = exercise
            self.reason = reason
        }
    }

    /// How long it took (`WorkoutRecord.minutes`).
    public let minutes: Int
    /// One an exercise with a PR, in the session's order.
    public let records: [Record]
    public let setsLogged: Int
    /// Every set the session planned for the week.
    public let setsPlanned: Int
    /// The average of the RPEs of the exercises rated with every set logged, as the demo counts them (`rps`). Nil
    /// when none was.
    public let averageRPE: Double?
    /// Every exercise with nothing logged, in the session's order.
    public let skipped: [Skip]

    /// The summary of `record`, finished, of `session` of `program`. Its PRs are judged against `histories`: what
    /// each exercise had done before this workout. Nil for a workout in progress.
    public init?(
        program: Program, session: Program.Session, record: WorkoutRecord, histories: [Exercise.ID: LiftHistory]
    ) {
        guard let minutes = record.minutes else { return nil }
        // The live workout's own rows and tags: what was planned, what was logged, which set is each PR.
        let workout = LiveWorkout(program: program, session: session, record: record, maxes: [:], histories: histories)
        let rows = workout.exercises.flatMap(\.rows)
        self.minutes = minutes
        records = workout.exercises.compactMap { entry in
            entry.record.map { Record(exercise: entry.exercise, kind: $0.kind, beaten: $0.beaten) }
        }
        setsLogged = rows.filter(\.isLogged).count
        setsPlanned = rows.count
        let ratings = workout.exercises.filter(\.isFinished).compactMap(\.rpe)
        averageRPE = ratings.isEmpty ? nil : Double(ratings.reduce(0, +)) / Double(ratings.count)
        skipped = workout.untouched.map {
            Skip(exercise: $0.exercise, reason: record.skipReasons[$0.exercise.id])
        }
    }
}
