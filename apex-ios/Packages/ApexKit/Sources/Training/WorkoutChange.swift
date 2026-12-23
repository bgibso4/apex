/// An exercise a workout holds that its session does not plan as it is: one that stands in for a planned exercise
/// (Swap), or one added (Add exercise). Kept with the workout (migration `v17`, `workout_change`) and read with it
/// (`WorkoutRecord.changes`).
public struct WorkoutChange: Equatable, Sendable {
    /// The exercise done.
    public let exerciseID: Exercise.ID
    /// The planned exercise it stands in for; nil for one added.
    public let replaces: Exercise.ID?
    /// The exercise itself when Ben made it in New exercise (the `exercise` table); nil for a built-in one, which a
    /// program holds.
    public let stored: Exercise?
    /// What Add exercise planned, kept with the change when it was made (migration `v20`) so every screen plans it
    /// the same, whenever it is read; nil for a swap, which keeps the planned exercise's work, and for an add kept
    /// before `v20`, which is worked out from last time as it was then (`LiveWorkout`).
    public let plan: Plan?
    /// Why a swap was made, as Ben picked it (migration `v26`); nil for none picked, and for an add.
    public let reason: SwapReason?

    public init(
        exerciseID: Exercise.ID,
        replaces: Exercise.ID?,
        stored: Exercise? = nil,
        plan: Plan? = nil,
        reason: SwapReason? = nil
    ) {
        self.exerciseID = exerciseID
        self.replaces = replaces
        self.stored = stored
        self.plan = plan
        self.reason = reason
    }
}

extension WorkoutChange {
    /// What each set of an added exercise counts.
    public enum PlanKind: String, Sendable {
        case reps
        case seconds
        case meters
    }

    /// An added exercise's sets and the kind of each: what its last time did, or sets to fill in when never done: three in a program's workout (the live demo's "Never done, you fill in the first set", `0/3`), one in a
    /// workout without a program (its mock 4a, "1 set, no history yet").
    public struct Plan: Equatable, Sendable {
        public let sets: Int
        public let kind: PlanKind
        /// The first set's reps, seconds or meters last time; 0 when never done. The live screen's numbers come from
        /// last time set by set; this is what Session detail's target reads.
        public let amount: Int

        public init(sets: Int, kind: PlanKind, amount: Int) {
            self.sets = sets
            self.kind = kind
            self.amount = amount
        }

        /// A never-done exercise's sets in a program's workout.
        public static let setsWhenNeverDone = 3

        /// The plan of an exercise added now, from `last`, its last time; with none, `neverDone` sets counted as
        /// the exercise says (`countedBy`: the catalogue page's step 3), to fill in. A plan keeps no round
        /// (`workout_change` checks its kind), so a round is filled in as reps.
        public init(last: LastTime?, countedBy: Exercise.CountedBy = .reps, neverDone: Int = setsWhenNeverDone) {
            guard let last else {
                self.init(sets: neverDone, kind: Self.kind(of: countedBy), amount: 0)
                return
            }
            let first = last.inOrder.first
            let (kind, amount): (PlanKind, Int) =
                if let seconds = first?.seconds {
                    (.seconds, seconds)
                } else if let meters = first?.meters, first?.reps == nil {
                    (.meters, meters)
                } else {
                    (.reps, first?.reps ?? 0)
                }
            self.init(sets: last.sets.count, kind: kind, amount: amount)
        }

        private static func kind(of countedBy: Exercise.CountedBy) -> PlanKind {
            switch countedBy {
            case .reps, .round: .reps
            case .time: .seconds
            case .distance: .meters
            }
        }

        /// The work each set plans.
        var work: SetWork.Amount {
            switch kind {
            case .reps: .reps(amount)
            case .seconds: .seconds(amount)
            case .meters: .meters(amount)
            }
        }
    }
}
