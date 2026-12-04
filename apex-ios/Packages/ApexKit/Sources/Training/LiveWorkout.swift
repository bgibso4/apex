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
        /// The set that is a PR, and its kind: worked out from the sets as stored at every read, so unticking it
        /// or editing it below the record takes it away at once (workout-notes, "PRs during the workout").
        public let record: PersonalRecord?
        /// What the progression prompt offers it, once every set is logged and it is rated. Nil when nothing is.
        public let offer: Progression?
        /// Ben's answer to that offer. An answer to another offer (a set changed since) is none: it is worked out
        /// again (workout-notes).
        public let answer: ProgressionAnswer?
        /// The planned exercise it stands in for (Swap): the card's "for Barbell Row". Nil when it is the plan's own.
        public let replaced: Exercise?
        /// Ben added it to the workout (Add exercise): no session plans it.
        public let isAdded: Bool

        /// The prompt shows, unanswered: its card stays open, and leaving it is a no.
        public var isAsking: Bool { asked != nil }
        /// The offer the prompt asks about, unanswered. Nil when nothing is asked.
        public var asked: Progression? { answer == nil ? offer : nil }

        public var exercise: Exercise { planned.exercise }
        /// Every set logged.
        public var isFinished: Bool { rows.allSatisfy(\.isLogged) }
        /// A set logged: enough for Continue and Finish workout (APEX README, "end buttons").
        public var isStarted: Bool { rows.contains(where: \.isLogged) }
        /// Its sets are sets of reps, whose reps must be known to log one.
        public var takesReps: Bool {
            if case .reps = planned.amount { true } else { false }
        }
        /// Its sets are distances, alone or carried: what the set editor's wheel and a card's columns hold.
        public var takesMeters: Bool {
            if case .meters = planned.amount { true } else { false }
        }
        /// Its sets are times: a hold, timed work, a carry by time, a run.
        public var takesSeconds: Bool { planned.amount.isTimed }
        /// Its timed sets run on the card's clock: ▶ starts one, ■ stops it, a set time logs itself at zero (APEX
        /// README, "Workout session, timed sets"). A time on an exercise with no timing is a tick (the Easy Run).
        public var isClocked: Bool { takesSeconds && exercise.timing != nil }
        /// Set `number` is its PR: the one answer for the live card, its haptic and Session detail.
        public func isRecord(_ number: Int) -> Bool { record?.set == number }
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

    /// The timed set running: its set time, and the moment it runs out; a set to failure has neither and counts up.
    public struct Running: Equatable, Sendable {
        public let exerciseID: Exercise.ID
        public let number: Int
        /// Its set time: the set's own, as planned or entered. Nil for a set to failure.
        public let seconds: Int?
        public let startedAt: Date

        public init(exerciseID: Exercise.ID, number: Int, seconds: Int?, startedAt: Date) {
            self.exerciseID = exerciseID
            self.number = number
            self.seconds = seconds
            self.startedAt = startedAt
        }

        /// The moment its set time runs out. Nil for a set to failure, which runs until it is stopped.
        public var endsAt: Date? { seconds.map { startedAt.addingTimeInterval(TimeInterval($0)) } }

        /// What ■ logs at `moment`: the whole seconds done, at least 1 (the live demo's `Math.max(1, …)`), never
        /// more than its set time (workout-notes: "Stopped early, it logs the time actually done").
        public func secondsDone(at moment: Date) -> Int {
            let done = max(1, Int(moment.timeIntervalSince(startedAt)))
            return seconds.map { min($0, done) } ?? done
        }

        /// The workout ended at `moment` while it ran (Finish, the run's end): it is logged then, never before ▶ and
        /// never after it ran out, with the seconds done by that moment (issue 152, item 17: Ben, "a half-done set
        /// should be saved"). The store writes it, and Workout complete reads it, from this.
        public func stopped(at moment: Date) -> (moment: Date, seconds: Int) {
            let logged = max(moment, startedAt)
            let stopped = endsAt.map { min(logged, $0) } ?? logged
            return (stopped, secondsDone(at: stopped))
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
    /// The timed set running, with its set time. Nil when none runs.
    public let running: Running?
    private let rests: RestLengths
    private let sets: [LoggedSet]

    /// `record` is the workout as stored, `program` its program (nil without one: `session` is then
    /// `Program.Session.withoutProgram`, and every exercise is one Ben added); `maxes` the est. 1RMs, which plan a main lift's weight; `last` what was
    /// done in each exercise the last time, which any other weight starts from (5A); `histories` what each
    /// exercise's PRs are judged against; `plannedWeight` the pounds a main lift is planned at, `percent` of its
    /// est. 1RM: to 5 lb unless the screen gives its Weight setting's step (`Measures.plannedWeight`, 2.5 kg).
    public init(
        program: Program?,
        session: Program.Session,
        record: WorkoutRecord,
        maxes: [Exercise.ID: Double],
        last: [Exercise.ID: LastTime] = [:],
        histories: [Exercise.ID: LiftHistory] = [:],
        plannedWeight: (_ percent: Double, _ max: Double) -> Double = {
            Double(PlannedWeight.pounds(percent: $0, of: $1))
        }
    ) {
        rests = program?.rests ?? .byKind
        sets = record.sets
        let written = Dictionary(
            session.exercises.map { ($0.exercise.id, $0) }, uniquingKeysWith: { first, _ in first })
        let stored = Dictionary(grouping: record.sets, by: \.exerciseID)
        let programs = (program.map { [$0] } ?? []) + Program.builtIn
        let planned = program.flatMap { program in record.place.map { program.planned(session, inWeek: $0.week) } }
        let changed = Self.changed(planned ?? [], by: record.changes, among: programs, last: last)
        let placed = WorkoutOrder.arranged(
            Array(changed.slots.enumerated()), by: record.order, id: { $0.element.id })
        exercises = placed.flatMap { place, slot in
            let superset: Int? =
                if case .superset = slot { place } else { nil }
            return slot.members.map { asPlanned in
                // Edit sets' count, where Ben changed it, in place of the plan's: every screen built on this agrees.
                let planned = asPlanned.withSets(record.setCounts[asPlanned.exercise.id])
                let id = planned.exercise.id
                let standsIn = changed.replaced[id]
                let kind = Self.kind(of: written[standsIn?.id ?? id])
                // A swapped-in exercise's weight starts from its own last time, never the other lift's est. 1RM.
                let rows = Self.rows(
                    planned,
                    stored: stored[id] ?? [],
                    maxes: maxes,
                    plannedWeight: plannedWeight,
                    last: kind == .mainLift && standsIn == nil ? nil : last[id],
                    fromLast: changed.added.contains(id)
                )
                let offer = Progression.offer(
                    planned,
                    isAccessory: planned.exercise.isAccessory(writtenAsOne: kind == .accessory),
                    rows: rows,
                    rpe: record.ratings[id],
                    lastWasHard: Progression.wasHard(last[id], of: id, among: programs)
                )
                return Entry(
                    planned: planned,
                    kind: kind,
                    superset: superset,
                    rows: rows,
                    last: last[id],
                    rpe: record.ratings[id],
                    record: PersonalRecord.of(stored[id] ?? [], history: histories[id]),
                    offer: offer,
                    answer: record.answers[id].flatMap { $0.offer == offer ? $0 : nil },
                    replaced: standsIn,
                    isAdded: changed.added.contains(id)
                )
            }
        }
        let exercises = exercises
        running = record.timer.flatMap { Self.running($0, in: exercises) }
    }

    /// The set `timer` runs: a set to failure counts up; any other runs against its set time, and without one
    /// does not run.
    private static func running(_ timer: WorkoutTimer, in exercises: [Entry]) -> Running? {
        guard let entry = exercises.first(where: { $0.exercise.id == timer.exerciseID }) else { return nil }
        let seconds: Int?
        if entry.planned.amount == .toFailure {
            seconds = nil
        } else {
            guard let set = entry.rows.first(where: { $0.number == timer.number })?.values.seconds else { return nil }
            seconds = set
        }
        return Running(exerciseID: timer.exerciseID, number: timer.number, seconds: seconds, startedAt: timer.startedAt)
    }

    /// The set logged last, by its moment: the rest runs from it, and the lock-screen card is on its exercise.
    public var lastLogged: LoggedSet? {
        sets.filter(\.isLogged).max { ($0.loggedAt ?? .distantPast) < ($1.loggedAt ?? .distantPast) }
    }

    /// How many exercises have every set logged: the header's count.
    public var finishedCount: Int { exercises.filter(\.isFinished).count }

    /// The exercises with nothing logged and no set running: those Finish records as skipped (the set running is
    /// logged by Finish).
    public var untouched: [Entry] {
        exercises.filter { !$0.isStarted && $0.exercise.id != running?.exerciseID }
    }

    /// How many exercises are untouched.
    public var notStarted: Int { untouched.count }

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
    /// 5A).
    public func canLog(_ exerciseID: Exercise.ID, _ number: Int) -> Bool {
        guard
            let entry = exercises.first(where: { $0.exercise.id == exerciseID }),
            let row = entry.rows.first(where: { $0.number == number })
        else { return false }
        if entry.exercise.takesWeight, row.values.pounds == nil { return false }
        return !entry.takesReps || row.values.reps != nil
    }

    /// Whether ▶ starts set `number` of `exerciseID`: a clocked exercise's earliest set not logged, which can be
    /// logged, while no set runs (workout-notes: "Only one set can run at a time"; the live demo starts only the
    /// next).
    public func canStart(_ exerciseID: Exercise.ID, _ number: Int) -> Bool {
        guard running == nil, let entry = exercises.first(where: { $0.exercise.id == exerciseID }) else {
            return false
        }
        return entry.isClocked && entry.nextSet == number && canLog(exerciseID, number)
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

    /// The rest the set logged last starts, whether it still runs or not: the lock-screen card is told when it
    /// ends. None while a timed set runs: ▶ ends the rest before it (the live demo). None once every set is
    /// logged: nothing is left to rest for (Ben, 2026-12-01: "on the last exercise of a workout, we don't need a
    /// rest").
    public var latestRest: Rest? {
        guard running == nil, finishedCount < exercises.count else { return nil }
        guard
            let last = lastLogged, let loggedAt = last.loggedAt, !last.restSkipped,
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
    /// other weight is the weight Ben took at the last time's progression prompt, else the same set's then
    /// (`LastTime.values(forSet:)`), and empty the first time (5A).
    /// `fromLast`: an added exercise, whose numbers are its last time's set by set, never a target's.
    private static func rows(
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

extension LiveWorkout.Entry {
    fileprivate var loggedCount: Int { rows.filter(\.isLogged).count }
}
