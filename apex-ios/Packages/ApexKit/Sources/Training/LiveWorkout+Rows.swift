/// How a live workout plans its exercises' rows: moved out of `LiveWorkout.swift`, which had reached its length
/// limits.
extension LiveWorkout {
    /// Each exercise as `session` writes it, by id: the first where one is written twice.
    static func written(_ session: Program.Session) -> [Exercise.ID: SessionExercise] {
        Dictionary(session.exercises.map { ($0.exercise.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    static func kind(of written: SessionExercise?) -> RestLengths.Kind {
        switch written?.plan {
        case .mainLift: .mainLift
        case .weeks(_, isAccessory: true): .accessory
        case .weeks, nil: .other
        }
    }

    /// Each set's numbers: as stored when a row holds them, else as planned. A main lift's weight is planned from
    /// its est. 1RM. A weight entered today is carried to the sets after it (workout-notes); before one is, any
    /// other weight is the weight Ben took at the last time's progression prompt, else the same set's then
    /// (`LastTime.values(forSet:)`), and empty the first time (5A).
    /// `fromLast`: an added exercise, whose numbers are its last time's set by set, never a target's.
    static func rows(
        _ planned: PlannedExercise,
        stored: [LoggedSet],
        maxes: [Exercise.ID: Double],
        plannedWeight: (_ percent: Double, _ max: Double) -> Double,
        last: LastTime?,
        fromLast: Bool = false
    ) -> [Row] {
        // A weight is its pounds and, when it was typed in kilograms, those as typed: carried together, so a kg
        // weight reaches the next sets as typed and an old one never outlives its pounds (issue 262, 4).
        var carried: Weight? = planned.percent.flatMap { percent in
            maxes[planned.exercise.id].map { Weight(pounds: plannedWeight(percent, $0)) }
        }
        // A set past the plan is drawn when one is stored: Edit session's Add set on a finished workout.
        let count = max(planned.sets, 1, stored.map(\.number).max() ?? 0)
        return (1...count).map { number in
            if let set = stored.first(where: { $0.number == number }) {
                carried = Weight(set.values) ?? carried
                return Row(number: number, values: set.values, isLogged: set.isLogged)
            }
            var values = SetValues()
            if fromLast {
                values = last?.valuesTaken(forSet: number) ?? SetValues()
            } else {
                switch planned.amount {
                case .reps(let reps): values.reps = reps
                // The time taken at last time's prompt, else the plan's (NEEDS BEN: then the plan's again).
                case .seconds(let seconds): values.seconds = last?.taken?.seconds ?? seconds
                case .meters(let meters): values.meters = meters
                // A set to failure's time is empty until it is run.
                case .round, .toFailure: break
                }
            }
            let lastWeight = Weight(taken: last?.taken) ?? last?.values(forSet: number).flatMap(Weight.init)
            let weight = planned.exercise.takesWeight ? carried ?? lastWeight : nil
            values.pounds = weight?.pounds
            values.kilograms = weight?.kilograms
            return Row(number: number, values: values, isLogged: false)
        }
    }

}

/// A set's weight: its pounds and, typed in kilograms, those as typed.
private struct Weight {
    let pounds: Double
    var kilograms: Double?

    init(pounds: Double, kilograms: Double? = nil) {
        self.pounds = pounds
        self.kilograms = kilograms
    }

    init?(_ values: SetValues) {
        guard let pounds = values.pounds else { return nil }
        self.init(pounds: pounds, kilograms: values.kilograms)
    }

    /// The weight taken at the progression prompt; none for a time taken, which keeps the weights.
    init?(taken: Progression.Target?) {
        guard let pounds = taken?.pounds else { return nil }
        self.init(pounds: pounds)
    }
}
