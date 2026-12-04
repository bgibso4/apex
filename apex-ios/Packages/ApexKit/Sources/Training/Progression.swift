/// What the progression prompt offers for next session: up or down, and the weight or, for a timed set, the set
/// time (APEX README, "when the progression prompt shows", `:124`, `:128`; workout-notes, "The progression prompt";
/// plan 2026-12-01-workout-finishing, 6c; plan 2026-12-03-timed-progression).
public struct Progression: Equatable, Sendable {
    public enum Direction: String, Sendable {
        /// "Felt easy. Go to 170 lb?"
        case stepUp = "up"
        /// "Felt hard twice. Drop to 160 lb?"
        case stepDown = "down"
    }

    /// What is offered: a weight, or a set time ("Felt easy. Go to 1:00?"), never both (a carry keeps its weight).
    public enum Target: Equatable, Sendable {
        case pounds(Double)
        case seconds(Int)

        public var pounds: Double? { if case .pounds(let pounds) = self { pounds } else { nil } }
        public var seconds: Int? { if case .seconds(let seconds) = self { seconds } else { nil } }

        /// `step` on, or back when negative: pounds, or whole seconds for a time (a weight's 2.5 kept by an
        /// exercise made timed steps 2 s).
        func adding(_ step: Double) -> Self {
            switch self {
            case .pounds(let pounds): .pounds(pounds + step)
            case .seconds(let seconds): .seconds(seconds + Int(step))
            }
        }

        var isAboveNothing: Bool {
            switch self {
            case .pounds(let pounds): pounds > 0
            case .seconds(let seconds): seconds > 0
            }
        }
    }

    public let direction: Direction
    /// What is offered: today's heaviest set or longest set time, plus or minus the exercise's step.
    public let target: Target

    public init(direction: Direction, target: Target) {
        self.direction = direction
        self.target = target
    }

    /// A weight offered.
    public init(direction: Direction, pounds: Double) {
        self.init(direction: direction, target: .pounds(pounds))
    }

    /// What an exercise is offered once every set is logged and it is rated, or nil. Only an accessory of the
    /// program in a week with an RPE cap (a deload states none) is asked: of sets of reps that take a weight, or
    /// of a set time (a bodyweight hold too). A set to failure and a distance are not (a distance's prompt is not
    /// designed, NEEDS BEN). Up: every set at its target or more and a rating under the cap. Down: today hard and
    /// the last time hard (`isHard`), never from one hard day.
    static func offer(
        _ planned: PlannedExercise, isAccessory: Bool, rows: [LiveWorkout.Row], rpe: Int?, lastWasHard: Bool
    ) -> Self? {
        let sets = rows.map(\.values)
        guard
            isAccessory, let cap = planned.rpeCap, let rpe, rows.allSatisfy(\.isLogged),
            let today = today(sets, planned: planned)
        else { return nil }
        let step = planned.exercise.progressionStep
        let isHard = isHard(sets, planned: planned, rpe: rpe)
        if rpe < cap, !isHard {
            return Self(direction: .stepUp, target: today.adding(step))
        }
        let down = today.adding(-step)
        guard lastWasHard, isHard, down.isAboveNothing else { return nil }
        return Self(direction: .stepDown, target: down)
    }

    /// What today's sets step from: the heaviest weight of sets of reps that take one, the longest of a set
    /// time; nil for any other work.
    private static func today(_ sets: [SetValues], planned: PlannedExercise) -> Target? {
        switch planned.amount {
        case .reps where planned.exercise.takesWeight: sets.compactMap(\.pounds).max().map(Target.pounds)
        case .seconds: sets.compactMap(\.seconds).max().map(Target.seconds)
        default: nil
        }
    }

    /// What it steps from: today's heaviest set or longest time, which ✕ keeps ("Next session · 165 lb").
    public func steppedFrom(by step: Double) -> Target {
        target.adding(direction == .stepUp ? -step : step)
    }

    /// A session of an exercise was hard: a set short of its target reps or set time (a planned set not done
    /// counts as missed; a time short, NEEDS BEN), or a rating of 10. Both count, whichever way it was hard
    /// (workout-notes).
    static func isHard(_ sets: [SetValues], planned: PlannedExercise, rpe: Int?) -> Bool {
        let isShort: (SetValues) -> Bool
        switch planned.amount {
        case .reps(let target): isShort = { ($0.reps ?? 0) < target }
        case .seconds(let target): isShort = { ($0.seconds ?? 0) < target }
        default: return false
        }
        return rpe == 10 || sets.count < planned.sets || sets.contains(where: isShort)
    }

    /// The exercise's last time was hard, read against what its own week asked: its program found by id among
    /// `programs`, its session and week. A last time this build cannot place is never hard.
    static func wasHard(_ last: LastTime?, of exerciseID: Exercise.ID, among programs: [Program]) -> Bool {
        guard
            let last, let origin = last.origin,
            let program = programs.first(where: { $0.id == origin.programID }),
            let session = program.sessions.first(where: { $0.id == origin.sessionID }),
            let planned = program.planned(session, inWeek: origin.week).flatMap(\.members)
                .first(where: { $0.exercise.id == exerciseID })
        else { return false }
        return isHard(last.inOrder, planned: planned.withSets(last.plannedSets), rpe: last.rpe)
    }
}

/// What Ben answered to the prompt: the offer, and whether he took it (✓) or not (✕, or the card left with the
/// prompt showing). Stored as he answered it, never what follows from it.
public struct ProgressionAnswer: Equatable, Sendable {
    public let offer: Progression
    public let taken: Bool

    public init(_ offer: Progression, taken: Bool) {
        self.offer = offer
        self.taken = taken
    }
}
