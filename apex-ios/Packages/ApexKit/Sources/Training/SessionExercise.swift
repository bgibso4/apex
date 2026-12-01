/// An exercise in a session of a program, with what the program asks of it.
public struct SessionExercise: Equatable, Sendable {
    public enum Plan: Equatable, Sendable {
        /// One of the program's main lifts: its work in every week is written once, in `Program.mainLifts`.
        case mainLift
        /// Its work in each week of the program, the first week first. An accessory follows its block's accessory
        /// scheme (the RPE it may reach); anything else the program lists (power, conditioning, core and movement
        /// work, in Ben's programs) follows none.
        case weeks([SetWork], isAccessory: Bool)
    }

    public let exercise: Exercise
    public let plan: Plan
    /// Words the target line adds, in the program's own: "then 1 box jump", "2-3 exercises". Nil for none.
    public let note: String?
    /// Each set is done once a side, and both sides are one set with one tick: the reps are a side's, never
    /// doubled (Ben, 2026-12-01, 6c).
    public let perSide: Bool

    public init(_ exercise: Exercise, _ plan: Plan, note: String? = nil, perSide: Bool = false) {
        self.exercise = exercise
        self.plan = plan
        self.note = note
        self.perSide = perSide
    }

    /// The same exercise, done once a side.
    package var eachSide: Self { Self(exercise, plan, note: note, perSide: true) }

    /// The same exercise, with `note` in its target line.
    package func noted(_ note: String) -> Self { Self(exercise, plan, note: note, perSide: perSide) }

    var isAccessory: Bool {
        if case .weeks(_, isAccessory: true) = plan { true } else { false }
    }
}

extension SessionExercise {
    package static func mainLift(_ exercise: Exercise) -> Self { Self(exercise, .mainLift) }

    package static func accessory(_ exercise: Exercise, _ weeks: [SetWork]) -> Self {
        Self(exercise, .weeks(weeks, isAccessory: true))
    }

    /// Work that is neither a main lift nor an accessory.
    package static func work(_ exercise: Exercise, _ weeks: [SetWork]) -> Self {
        Self(exercise, .weeks(weeks, isAccessory: false))
    }
}
