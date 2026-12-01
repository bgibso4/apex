import Foundation

/// A workout in progress: what the program plans for the session's week, with what was logged laid over it. The
/// rules of the live workout live here, so they are proved on the Mac (workout-notes, "Logging", "Supersets";
/// the decisions of 2026-12-01).
public struct LiveWorkout: Equatable, Sendable {
    /// One exercise of the workout: a member of a superset is one too (workout-notes: "Each member of a superset
    /// counts as one exercise").
    public struct Entry: Equatable, Sendable {
        public let planned: PlannedExercise
        /// The rest its sets start when it is on its own (`RestLengths`).
        public let kind: RestLengths.Kind
        /// The place in the session of the superset it belongs to. Nil on its own.
        public let superset: Int?
        public let rows: [Row]
        /// What was done in it the last time (the card's "Last …" line). Nil the first time.
        public let last: LastTime?
        /// Its RPE today, once rated.
        public let rpe: Int?

        public var exercise: Exercise { planned.exercise }
        /// Every set logged.
        public var isFinished: Bool { rows.allSatisfy(\.isLogged) }
        /// A set logged: enough for Continue and Finish workout (APEX README, "end buttons").
        public var isStarted: Bool { rows.contains(where: \.isLogged) }
        /// Its sets are sets of reps, whose reps must be known to log one. A test week's heavy single plans none:
        /// its weight alone logs it.
        public var takesReps: Bool {
            if case .reps = planned.amount { true } else { false }
        }
        /// Its sets are distances, alone or carried: what the set editor's wheel and a card's columns hold.
        public var takesMeters: Bool {
            if case .meters = planned.amount { true } else { false }
        }
        /// The earliest set not logged: always the next to log (workout-notes). Nil once every set is.
        public var nextSet: Int? { rows.first { !$0.isLogged }?.number }
    }

    /// A set of an exercise: its number and its numbers, planned or as stored.
    public struct Row: Equatable, Sendable {
        public let number: Int
        public let values: SetValues
        public let isLogged: Bool
    }

    /// The rest running: after which exercise's set, and when it ends.
    public struct Rest: Equatable, Sendable {
        public let exerciseID: Exercise.ID
        public let endsAt: Date

        public init(exerciseID: Exercise.ID, endsAt: Date) {
            self.exerciseID = exerciseID
            self.endsAt = endsAt
        }
    }

    /// Finish workout's state (APEX README, "end buttons").
    public enum Finish: Equatable, Sendable {
        /// Tonal, "· N left": so many exercises have nothing logged.
        case left(Int)
        /// Blue: every exercise has a set logged.
        case everyExerciseStarted
        /// Moss: every set of every exercise is logged.
        case everySetLogged
    }

    public let exercises: [Entry]
    private let rests: RestLengths
    private let sets: [LoggedSet]

    /// `record` is the workout as stored; `maxes` the est. 1RMs, which plan a main lift's weight; `last` what was
    /// done in each exercise the last time, which any other weight starts from (5A).
    public init(
        program: Program,
        session: Program.Session,
        record: WorkoutRecord,
        maxes: [Exercise.ID: Double],
        last: [Exercise.ID: LastTime] = [:]
    ) {
        rests = program.rests
        sets = record.sets
        let written = Dictionary(
            session.exercises.map { ($0.exercise.id, $0) }, uniquingKeysWith: { first, _ in first })
        let stored = Dictionary(grouping: record.sets, by: \.exerciseID)
        exercises = program.planned(session, inWeek: record.week).enumerated().flatMap { place, slot in
            let superset: Int? =
                if case .superset = slot { place } else { nil }
            return slot.members.map { planned in
                let id = planned.exercise.id
                let kind = Self.kind(of: written[id])
                return Entry(
                    planned: planned,
                    kind: kind,
                    superset: superset,
                    rows: Self.rows(
                        planned, stored: stored[id] ?? [], maxes: maxes, last: kind == .mainLift ? nil : last[id]),
                    last: last[id],
                    rpe: record.ratings[id]
                )
            }
        }
    }

    /// How many exercises have every set logged: the header's count.
    public var finishedCount: Int { exercises.filter(\.isFinished).count }

    /// How many exercises have nothing logged.
    public var notStarted: Int { exercises.filter { !$0.isStarted }.count }

    public var finish: Finish {
        if exercises.allSatisfy(\.isFinished) { return .everySetLogged }
        return notStarted == 0 ? .everyExerciseStarted : .left(notStarted)
    }

    /// The first exercise not finished, in the session's order: the one open on arrival (workout-notes). In a
    /// superset, its open member. Nil when every set is logged.
    public var firstUnfinished: Exercise.ID? {
        guard let entry = exercises.first(where: { !$0.isFinished }) else { return nil }
        return entry.superset.flatMap(openMember(ofSuperset:)) ?? entry.exercise.id
    }

    /// Whether set `number` of `exerciseID` can be ticked: its exercise takes a weight and it has one, and its
    /// reps are known when it is a set of reps. A first weight is entered before set 1 is ticked (Ben, 2026-12-01,
    /// 5A). A test week's heavy single plans no reps: its weight alone logs it.
    public func canLog(_ exerciseID: Exercise.ID, _ number: Int) -> Bool {
        guard
            let entry = exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return false }
        if entry.exercise.takesWeight, row.values.pounds == nil { return false }
        if entry.takesReps, row.values.reps == nil { return false }
        return entry.planned.amount != nil || row.values.pounds != nil
    }

    /// The member of the superset at `place` that is open: of those with a set left, the first with the fewest
    /// rounds logged. Logging its round opens the next; after the last, the first (workout-notes, "Supersets").
    public func openMember(ofSuperset place: Int) -> Exercise.ID? {
        let members = exercises.filter { $0.superset == place && !$0.isFinished }
        let fewest = members.map(\.loggedCount).min()
        return members.first { $0.loggedCount == fewest }?.exercise.id
    }

    /// The rest running at `moment`: from the set logged last, for its kind's length, unless it was skipped or a
    /// superset's member that is not its round's last (the next member opens instead). Nil once it has run out.
    public func rest(at moment: Date) -> Rest? {
        latestRest.flatMap { $0.endsAt > moment ? $0 : nil }
    }

    /// The latest rest at `moment`, and whether it has run out: what the haptic at zero keys on.
    public func restClock(at moment: Date) -> RestClock {
        RestClock(rest: latestRest, ranOut: latestRest.map { $0.endsAt <= moment } ?? false)
    }

    /// The rest the set logged last starts, at a moment: what it is, and whether it is over.
    public struct RestClock: Equatable, Sendable {
        public let rest: Rest?
        public let ranOut: Bool

        /// It reached zero since `before`: the same rest, running then and over now. Never when the rest changed
        /// (a set logged, un-logged or its rest skipped), whatever the rest it became had done.
        public func reachedZero(since before: Self) -> Bool {
            rest != nil && rest == before.rest && !before.ranOut && ranOut
        }
    }

    /// The rest the set logged last starts, whether it still runs or not.
    private var latestRest: Rest? {
        let last = sets.filter(\.isLogged).max { ($0.loggedAt ?? .distantPast) < ($1.loggedAt ?? .distantPast) }
        guard
            let last, let loggedAt = last.loggedAt, !last.restSkipped,
            let entry = exercises.first(where: { $0.exercise.id == last.exerciseID }),
            let kind = restKind(after: entry, number: last.number)
        else { return nil }
        let endsAt = loggedAt.addingTimeInterval(TimeInterval(rests.seconds(after: kind)))
        return Rest(exerciseID: entry.exercise.id, endsAt: endsAt)
    }

    private func restKind(after entry: Entry, number: Int) -> RestLengths.Kind? {
        guard let place = entry.superset else { return entry.kind }
        let round = exercises.filter { $0.superset == place && $0.rows.contains { $0.number == number } }
        return round.last?.exercise.id == entry.exercise.id ? .round : nil
    }

    private static func kind(of written: SessionExercise?) -> RestLengths.Kind {
        switch written?.plan {
        case .mainLift: .mainLift
        case .weeks(_, isAccessory: true): .accessory
        case .weeks, nil: .other
        }
    }

    /// Each set's numbers: as stored when a row holds them, else as planned. A main lift's weight is planned from
    /// its est. 1RM. A weight entered today is carried to the sets after it (workout-notes); before one is, any
    /// other weight is the same set's the last time (`LastTime.values(forSet:)`), and empty the first time (5A).
    private static func rows(
        _ planned: PlannedExercise, stored: [LoggedSet], maxes: [Exercise.ID: Double], last: LastTime?
    ) -> [Row] {
        let plannedWeight = planned.percent.flatMap { percent in
            maxes[planned.exercise.id].map { Double(PlannedWeight.pounds(percent: percent, of: $0)) }
        }
        var carried = plannedWeight
        return (1...max(planned.sets, 1)).map { number in
            if let set = stored.first(where: { $0.number == number }) {
                carried = set.values.pounds ?? carried
                return Row(number: number, values: set.values, isLogged: set.isLogged)
            }
            var values = SetValues()
            switch planned.amount {
            case .reps(let reps): values.reps = reps
            case .seconds(let seconds): values.seconds = seconds
            case .meters(let meters): values.meters = meters
            case .round, nil: break
            }
            let lastWeight = last?.values(forSet: number)?.pounds
            values.pounds = planned.exercise.takesWeight ? carried ?? lastWeight : nil
            return Row(number: number, values: values, isLogged: false)
        }
    }
}

extension LiveWorkout.Entry {
    fileprivate var loggedCount: Int { rows.filter(\.isLogged).count }
}
