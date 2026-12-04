/// What the progression prompt offers for next session: up or down, and the weight (APEX README, "when the
/// progression prompt shows"; workout-notes, "The progression prompt"; plan 2026-12-01-workout-finishing, 6c).
public struct Progression: Equatable, Sendable {
    public enum Direction: String, Sendable {
        /// "Felt easy. Go to 170 lb?"
        case stepUp = "up"
        /// "Felt hard twice. Drop to 160 lb?"
        case stepDown = "down"
    }

    public let direction: Direction
    /// The weight offered: the heaviest set today, plus or minus the exercise's step.
    public let pounds: Double

    public init(direction: Direction, pounds: Double) {
        self.direction = direction
        self.pounds = pounds
    }

    /// What an exercise is offered once every set is logged and it is rated, or nil. Only an accessory of the
    /// program that takes a weight, of sets of reps, in a week with an RPE cap (a deload states none) is asked: a
    /// timed set's prompt and a distance's are not built (NEEDS BEN). Up: every set at its target reps or more and
    /// a rating under the cap. Down: today hard and the last time hard (`isHard`), never from one hard day.
    static func offer(
        _ planned: PlannedExercise, isAccessory: Bool, rows: [LiveWorkout.Row], rpe: Int?, lastWasHard: Bool
    ) -> Self? {
        guard
            isAccessory, planned.exercise.takesWeight, case .reps = planned.amount, let cap = planned.rpeCap,
            let rpe, rows.allSatisfy(\.isLogged),
            let heaviest = rows.compactMap(\.values.pounds).max()
        else { return nil }
        let step = planned.exercise.progressionStep
        if rpe < cap, !isHard(rows.map(\.values), planned: planned, rpe: rpe) {
            return Self(direction: .stepUp, pounds: heaviest + step)
        }
        guard lastWasHard, isHard(rows.map(\.values), planned: planned, rpe: rpe), heaviest - step > 0 else {
            return nil
        }
        return Self(direction: .stepDown, pounds: heaviest - step)
    }

    /// The weight it steps from: today's heaviest set, which ✕ keeps ("Next session · 165 lb").
    public func steppedFrom(by step: Double) -> Double {
        direction == .stepUp ? pounds - step : pounds + step
    }

    /// A session of an exercise was hard: a set under its target reps (a planned set not done counts as missed),
    /// or a rating of 10. Both count, whichever way it was hard (workout-notes).
    static func isHard(_ sets: [SetValues], planned: PlannedExercise, rpe: Int?) -> Bool {
        guard case .reps(let target) = planned.amount else { return false }
        return rpe == 10 || sets.count < planned.sets || sets.contains { ($0.reps ?? 0) < target }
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
