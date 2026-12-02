import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What the Program summary's tests share: the sample Pillars run of their fixture, workouts done in it, and the
/// summary Home opens.
protocol SummaryTesting {
    var fixture: LiveFixture { get }
}

extension SummaryTesting {

    func lift(_ pounds: Double, _ reps: Int) -> SetValues {
        SetValues(pounds: pounds, reps: reps)
    }

    /// Every set of `id` that week `week`'s `session` plans, each at `values`.
    func every(_ id: String, week: Int, session: String, _ values: SetValues) throws -> [Int: SetValues] {
        let program = try Program.sample("pillars")
        let planned = try #require(program.sessions.first { $0.id == session })
        let sets = try #require(
            program.planned(planned, inWeek: week).flatMap(\.members).first { $0.exercise.id == id }?.sets)
        return Dictionary(uniqueKeysWithValues: (1...sets).map { ($0, values) })
    }

    /// Every set week `week`'s `session` plans.
    func plannedSets(week: Int, session id: String) throws -> Int {
        let program = try Program.sample("pillars")
        let session = try #require(program.sessions.first { $0.id == id })
        return program.planned(session, inWeek: week).flatMap(\.members).map(\.sets).reduce(0, +)
    }

    /// Every session of week `week` done.
    func doAll(ofWeek week: Int) throws {
        for session in try Program.sample("pillars").sessionsInOrder {
            try done(week: week, session: session.id)
        }
    }

    /// Starts and finishes session `session` of week `week`, with `sets` logged and `ratings` given, `minutes`
    /// long, an hour on from the last each time so the history keeps their order.
    func done(
        week: Int,
        session: String,
        sets: [String: [Int: SetValues]] = [:],
        ratings: [String: Int] = [:],
        ticked: Set<ProtocolTick> = [],
        minutes: Int = 54
    ) throws {
        let start = fixture.clock.now
        try fixture.store.startWorkout(week: week, sessionID: session, at: start, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try fixture.store.logSet(exerciseID: id, number: number, values: set, at: start, in: .gmt)
            }
        }
        for tick in ticked {
            try fixture.store.tick(tick, at: start, in: .gmt)
        }
        for (id, rpe) in ratings {
            try fixture.store.rate(exerciseID: id, rpe: rpe)
        }
        try fixture.store.finishWorkout(at: start.addingTimeInterval(Double(minutes) * 60))
        fixture.clock.now = start.addingTimeInterval(Double(max(minutes, 60)) * 60)
    }

    func home(_ storage: (any AppStorage)? = nil, recovery: (any RecoverySource)? = nil) -> HomeModel {
        let today = fixture.today
        let clock = fixture.clock
        return HomeModel(
            programs: ProgramsModel(
                programs: Program.samples,
                storage: storage ?? fixture.store,
                today: { today.day },
                now: { clock.now },
                zone: { .gmt }
            ),
            recovery: recovery)
    }

    func summary(on home: HomeModel) throws -> ProgramSummary {
        home.openSummary()
        guard case .summary(let model) = home.path.last, case .loaded(let page) = model.page else {
            throw NoSummary(path: "\(home.path)")
        }
        return page
    }
}

private struct NoSummary: Error {
    let path: String
}
