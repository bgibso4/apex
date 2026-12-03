import Training

/// A session laid out for reading before it is trained: its warm-up, its exercises and its post-workout
/// protocols, as one week of the program asks them. The Workout tab and a session's preview both
/// show it. Design: design/export/app/workout.dc.html; workout-notes, "The Workout tab at rest".
public nonisolated struct SessionPlan: Hashable, Sendable {
    /// The lists that have rows, in their order. A part a session does not have is not there.
    public let sections: [PlanSection]

    /// `sessions` in week `number` of `program`. More than one is a day that plans several: their lists follow
    /// each other. `maxes` are the est. 1RMs in pounds by exercise: a main lift with one shows its weight, in
    /// `measures`.
    package init(
        of sessions: [Program.Session],
        inWeek number: Int,
        of program: Program,
        maxes: [Exercise.ID: Double],
        measures: Measures = .standard
    ) {
        // A number that is no week's asks nothing: no warm-up stands alone over no exercises.
        guard program.blockIndex(ofWeek: number) != nil else {
            sections = []
            return
        }
        let slots = sessions.flatMap { program.planned($0, inWeek: number) }
        sections = [
            Self.protocols("Warm-up", sessions.flatMap(\.warmUp), saysHowLong: true),
            Self.exercises(slots, maxes: maxes, measures: measures),
            Self.protocols("Post-workout", sessions.flatMap(\.postWorkout), saysHowLong: false),
        ].compactMap(\.self)
    }

    /// "6 exercises", "1 exercise": how many exercises `sessions` list, each member of a superset one. Nil for
    /// none: a session that lists no exercises says nothing of them. The one count a card of a session shows, on
    /// Home, on the Workout tab and on a preview. It counts what the sessions list, which is how many rows a week
    /// lays out as long as every exercise has work in every week, as every exercise of the built-in programs does.
    package static func count(of sessions: [Program.Session]) -> String? {
        let exercises = sessions.reduce(0) { $0 + $1.exercises.count }
        switch exercises {
        case 0: return nil
        case 1: return "1 exercise"
        default: return "\(exercises) exercises"
        }
    }

    /// A list of protocols: each its name and what it is made of, or its minutes, or nothing at its right when the
    /// program states neither (a finisher of "Row"). The warm-up says how long it takes at its label's right: the
    /// sum of what its protocols state, "13 min", where the demo writes "about 12 min" (Ben, 2026-12-01, issue
    /// 147: "I don't like the about 13 minutes though. That does not look good. I think we just maybe say 13 min").
    private static func protocols(_ title: String, _ list: [TrainingProtocol], saysHowLong: Bool) -> PlanSection? {
        guard !list.isEmpty else { return nil }
        let rows = list.map { PlanRow(name: $0.name, amount: $0.detail ?? $0.minutes.map(minutes) ?? "") }
        let total = list.reduce(0) { $0 + ($1.minutes ?? 0) }
        return PlanSection(title: title, note: saysHowLong ? minutes(total) : nil, groups: [.rows(rows)])
    }

    /// The exercises as the card's groups: plain rows run together, and each superset is a group of its own.
    private static func exercises(
        _ slots: [ExerciseSlot<PlannedExercise>], maxes: [Exercise.ID: Double], measures: Measures
    ) -> PlanSection? {
        guard !slots.isEmpty else { return nil }
        var groups: [PlanSection.Group] = []
        for slot in slots {
            switch slot {
            case .single(let exercise):
                let row = row(exercise, maxes: maxes, measures: measures, isOneRound: false)
                if case .rows(let rows) = groups.last {
                    groups[groups.count - 1] = .rows(rows + [row])
                } else {
                    groups.append(.rows([row]))
                }
            case .superset(let members):
                // Rounds are the sets its members share. When they differ no number is true of the superset.
                let sets = Set(members.map(\.sets))
                let shared = sets.count == 1 ? sets.first : nil
                groups.append(
                    .superset(
                        rounds: shared.map { $0 == 1 ? "1 round" : "\($0) rounds" },
                        rows: members.map { row($0, maxes: maxes, measures: measures, isOneRound: shared != nil) }
                    ))
            }
        }
        return PlanSection(title: "Exercises", groups: groups)
    }

    private static func row(
        _ planned: PlannedExercise, maxes: [Exercise.ID: Double], measures: Measures, isOneRound: Bool
    ) -> PlanRow {
        // A weight is planned only for a main lift with an est. 1RM. An accessory's comes from his own last
        // session, which nothing records yet; no weight is ever estimated (workout-decisions, Review).
        let weight = planned.percent.flatMap { percent in
            maxes[planned.exercise.id].map { measures.weightWithUnit(measures.plannedWeight(percent: percent, of: $0)) }
        }
        let note = [
            planned.percent.map(ProgressionText.percent), planned.rpeCap.map { "RPE ≤ \($0)" }, planned.note,
        ]
        .compactMap(\.self)
        return PlanRow(
            name: planned.exercise.name,
            amount: [amount(planned, isOneRound: isOneRound), weight].compactMap(\.self).joined(separator: " · "),
            note: note.isEmpty ? nil : note.joined(separator: " · ")
        )
    }

    /// "4 × 8", "3 × 30 sec", "3 × 60 m", "3 × 8 per side", "3 rounds"; the one set's amount alone for a single
    /// run or hold ("30 min") and for one round of a superset ("8"); "Heavy single" in a week that tests.
    private static func amount(_ planned: PlannedExercise, isOneRound: Bool) -> String {
        if planned.isHeavySingle { return ProgressionText.scheme(of: .test) }
        let written = amountWithoutSides(planned, planned.amount, isOneRound: isOneRound)
        return planned.perSide ? "\(written) per side" : written
    }

    private static func amountWithoutSides(
        _ planned: PlannedExercise, _ amount: SetWork.Amount, isOneRound: Bool
    ) -> String {
        let each: String
        switch amount {
        case .reps(let reps):
            // One set of reps still says so: "1 × 1".
            return isOneRound ? "\(reps)" : "\(planned.sets) × \(reps)"
        case .seconds(let seconds):
            each = duration(seconds)
        case .toFailure:
            each = toFailure
        case .meters(let meters):
            each = "\(meters) m"
        case .round:
            return isOneRound || planned.sets == 1 ? "1 round" : "\(planned.sets) rounds"
        }
        return isOneRound || planned.sets == 1 ? each : "\(planned.sets) × \(each)"
    }

    /// A set to failure's work, in a plan and a target: "3 × to failure" (the live demo draws "To failure" alone
    /// on its card; a plan's row is not drawn, so this is the plainest default).
    static let toFailure = "to failure"
    /// The same words heading a card's target: "To failure".
    static let toFailureTarget = "To failure"

    private static let secondsInAMinute = 60
    /// From here a time is written in minutes: the demo writes "60 sec" for a stretch and "30 min" for a run.
    private static let writtenInMinutesFrom = 120

    /// "30 sec", "15 min", "6 min 30 sec".
    private static func duration(_ seconds: Int) -> String {
        guard seconds >= writtenInMinutesFrom else { return "\(seconds) sec" }
        let (whole, rest) = seconds.quotientAndRemainder(dividingBy: secondsInAMinute)
        return rest == 0 ? minutes(whole) : "\(minutes(whole)) \(rest) sec"
    }

    private static func minutes(_ count: Int) -> String { "\(count) min" }
}
