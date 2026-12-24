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
    /// Every set the session planned for the week, and its adds' (Add exercise's plan). Without a program, only the
    /// adds'.
    public let setsPlanned: Int
    /// Whether a program planned it: without one there is no plan to count the sets against (plan
    /// 2026-12-04-workout-without-a-program, mock 5: "10 sets", not "10 of 21").
    public let hasPlan: Bool
    /// The average of the RPEs of the exercises rated with every set logged, as the demo counts them (`rps`). Nil
    /// when none was.
    public let averageRPE: Double?
    /// Every exercise with nothing logged, in the session's order.
    public let skipped: [Skip]
    /// Every exercise Ben added with a set logged, in the workout's order, with how many sets (Workout complete's
    /// Added: the live demo's `addRows`).
    public let added: [Added]
    /// Every exercise swapped in, in the workout's order, with the planned one it stood in for (Swapped).
    public let swapped: [Swapped]

    public struct Added: Equatable, Sendable {
        public let exercise: Exercise
        /// The sets logged.
        public let sets: Int
    }

    public struct Swapped: Equatable, Sendable {
        public let exercise: Exercise
        /// The planned exercise it stood in for.
        public let replaced: Exercise
        /// Why, where Ben said.
        public let reason: SwapReason?
    }

    /// The summary of `record`, finished, of `session` of `program` (nil: without one). Its PRs are judged against `histories`: what
    /// each exercise had done before this workout; `catalog` names its exercises as Ben edited them. Nil for a
    /// workout in progress.
    public init?(
        program: Program?,
        session: Program.Session,
        record: WorkoutRecord,
        histories: [Exercise.ID: LiftHistory],
        catalog: ExerciseCatalog = .unedited
    ) {
        guard let minutes = record.minutes else { return nil }
        // The live workout's own rows and tags: what was planned, what was logged, which set is each PR.
        let workout = LiveWorkout(
            program: program, session: session, record: record, maxes: [:], histories: histories, catalog: catalog)
        let rows = workout.exercises.flatMap(\.rows)
        self.minutes = minutes
        records = workout.exercises.compactMap { entry in
            entry.record.map { Record(exercise: entry.exercise, kind: $0.kind, beaten: $0.beaten) }
        }
        setsLogged = rows.filter(\.isLogged).count
        setsPlanned = rows.count
        hasPlan = program != nil
        let ratings = workout.exercises.filter(\.isFinished).compactMap(\.rpe)
        averageRPE = ratings.isEmpty ? nil : Double(ratings.reduce(0, +)) / Double(ratings.count)
        added = workout.exercises.filter { $0.isAdded && $0.isStarted }.map {
            Added(exercise: $0.exercise, sets: $0.rows.filter(\.isLogged).count)
        }
        swapped = workout.exercises.compactMap { entry in
            entry.replaced.map { Swapped(exercise: entry.exercise, replaced: $0, reason: entry.swapReason) }
        }
        skipped = workout.untouched.map {
            Skip(exercise: $0.exercise, reason: record.skipReasons[$0.exercise.id])
        }
    }
}
