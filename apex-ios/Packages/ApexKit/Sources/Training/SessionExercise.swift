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

    public init(_ exercise: Exercise, _ plan: Plan) {
        self.exercise = exercise
        self.plan = plan
    }

    public var isAccessory: Bool {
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
