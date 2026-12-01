#if DEBUG
    import Core
    import Foundation
    import ScreenModels
    import Store
    import Training

    /// Sample history for APEX Dev's database (the device lab): Pillars, Ben's program, started on its week's
    /// first day three weeks before today's week, so today is in week 4, the heaviest before its first deload, and
    /// every session dated before today done as planned, at 5:30 pm. Main lifts are planned from the designed
    /// states' sample est. 1RMs, so they climb week on week: the latest week holds PRs, and today's can set more.
    /// Every other weight starts from the fixtures' and carries from the last time, as the live workout's does.
    /// Today's session is left to do, so its cards say what was done last time. Debug builds only: it empties the
    /// database it fills.
    public struct SampleHistory: SampleData {
        private let store: Store
        private let program: Program?
        private let today: () -> Day
        private let zone: () -> TimeZone

        /// Ben's Pillars, as the app has it.
        public static let pillars = Program.builtIn.first { $0.id == "pillars" }
        /// The weeks before today's that are done whole.
        private static let weeksBefore = 3
        /// The designed states' sample est. 1RMs where they name a lift of Pillars, and numbers of the same kind for
        /// the rest. Sample numbers, never Ben's: his are data, brought over later.
        private static let maxes: [Exercise.ID: Double] = [
            Exercise.backSquat.id: Program.sampleMaxes[Exercise.backSquat.id] ?? 0,
            Exercise.overheadPress.id: Program.sampleMaxes[Exercise.overheadPress.id] ?? 0,
            Exercise.inclineBenchPress.id: 235,
            Exercise.barbellRow.id: 225,
            Exercise.zercherSquat.id: 275,
            Exercise.romanianDeadlift.id: 335,
        ]
        /// The first weight of an exercise that takes one and is no main lift: the fixtures' where they log it
        /// (`DesignedState.lastWeek`), and a light dumbbell's otherwise.
        private static let firstPounds: [Exercise.ID: Double] = [
            "weighted-pull-up": 42.5, "hammer-curl": 30, "suitcase-carry": 70,
        ]
        private static let otherFirstPounds = 25.0
        /// A planned set's place in the workout: so many minutes after the one before.
        private static let minutesPerSet = 3.0
        /// Every exercise is rated this, or its cap when it has one, within what the RPE row offers (6 to 10).
        private static let rpe = 7
        private static let ratings = 6...10

        /// `today` is the phone's day, and `zone` the zone the workouts are dated in. `program` is Pillars, but in a
        /// test.
        public init(
            store: Store,
            program: Program? = Self.pillars,
            today: @escaping () -> Day,
            zone: @escaping () -> TimeZone
        ) {
            self.store = store
            self.program = program
            self.today = today
            self.zone = zone
        }

        public func empty() throws {
            try store.eraseEverything()
        }

        /// Replaces everything with the sample history. One that fails part way empties the database again: no
        /// half history is left behind it, and no workout open since weeks ago.
        @discardableResult public func fill() throws -> SampleSummary {
            guard let program else { throw Failure.noPillars }
            let today = today()
            let zone = zone()
            var startedOn = today.adding(days: -Self.weeksBefore * 7)
            while startedOn.weekday != program.weekStart { startedOn = startedOn.adding(days: -1) }
            let run = ProgramRun(programID: program.id, startedOn: startedOn)
            var done: [Int] = []
            try store.quietly { store in
                do {
                    try store.eraseEverything()
                    try store.startRun(of: program.id, on: startedOn)
                    for (lift, pounds) in Self.maxes { try store.setEstimatedMax(pounds, for: lift) }
                    for week in 1...program.weekCount {
                        for scheduled in run.sessions(inWeek: week, of: program) {
                            guard let day = scheduled.day, day < today else { continue }
                            try Self.train(
                                scheduled.session, week: week, of: program, at: Self.evening(of: day, in: zone), store)
                            done.append(week)
                        }
                    }
                } catch {
                    try store.eraseEverything()
                    throw error
                }
            }
            return SampleSummary(program: program.name, workouts: done.count, weeks: Set(done).count)
        }

        /// Does `session` of `week` as planned, from `start`: every protocol ticked, every set logged, every exercise
        /// rated, and finished, all in the zone the start is in.
        private static func train(
            _ session: Program.Session, week: Int, of program: Program, at start: ZonedMoment, _ store: Store
        ) throws {
            var moment = start.moment
            let zone = start.zone
            try store.startWorkout(week: week, sessionID: session.id, at: moment, in: zone)
            for item in session.warmUp { try store.tick(ProtocolTick(.warmUp, item.name), at: moment, in: zone) }
            guard let record = try store.openWorkout() else { throw Failure.notStarted(session.id) }
            let ids = session.exercises.map(\.exercise.id)
            let live = LiveWorkout(
                program: program, session: session, record: record, maxes: maxes, last: try store.lastTimes(of: ids))
            for entry in live.exercises {
                for row in entry.rows {
                    var values = row.values
                    if entry.exercise.takesWeight, values.pounds == nil {
                        values.pounds = firstPounds[entry.exercise.id] ?? otherFirstPounds
                    }
                    moment.addTimeInterval(minutesPerSet * 60)
                    try store.logSet(
                        exerciseID: entry.exercise.id, number: row.number, values: values, at: moment, in: zone)
                }
                let cap = entry.planned.rpeCap.map { min(max($0, ratings.lowerBound), ratings.upperBound) }
                try store.rate(exerciseID: entry.exercise.id, rpe: cap ?? rpe)
            }
            for item in session.postWorkout {
                try store.tick(ProtocolTick(.postWorkout, item.name), at: moment, in: zone)
            }
            try store.finishWorkout(at: moment.addingTimeInterval(minutesPerSet * 60))
        }

        /// A moment, and the zone it is read in.
        private struct ZonedMoment {
            let moment: Date
            let zone: TimeZone
        }

        /// 5:30 pm on `day` where he was.
        private static func evening(of day: Day, in zone: TimeZone) throws -> ZonedMoment {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = zone
            let parts = day.iso.split(separator: "-").compactMap { Int($0) }
            let components = DateComponents(
                year: parts.first, month: parts.dropFirst().first, day: parts.last, hour: 17, minute: 30)
            guard parts.count == 3, let date = calendar.date(from: components) else {
                throw Failure.noEvening(day.iso)
            }
            return ZonedMoment(moment: date, zone: zone)
        }

        /// Why the sample history could not be written: a mistake in this code, shown in the lab as it is.
        nonisolated enum Failure: Error {
            case noPillars
            case notStarted(String)
            case noEvening(String)
        }
    }
#endif
