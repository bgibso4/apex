import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The live workout on the real store in memory, as its tests start it: the Workout demo's Pillars, started on
/// 2026-08-03, on Thursday 2026-08-20 (Upper Strength · Heavy Pull), with the bell wired.
final class LiveFixture {
    let store: Store
    let bell = StorageBell()
    let today: Today
    let clock: Moment
    private let programs: [Program]
    private let firstDay: String
    /// The app, kept: it listens to the bell, so a write made straight to the store reaches the workout only
    /// while it lives.
    private var app: AppModel?

    /// The Workout demo's Pillars, on Thursday 2026-08-20.
    convenience init() throws {
        try self.init(
            programs: Program.samples,
            firstDay: "2026-08-03",
            today: "2026-08-20",
            clock: 1_787_234_400  // 2026-08-20T14:00:00Z
        )
    }

    private init(programs: [Program], firstDay: String, today: String, clock: TimeInterval) throws {
        store = try Store(.inMemory, bell: bell)
        self.programs = programs
        self.firstDay = firstDay
        self.today = Today(today)
        self.clock = Moment(clock)
    }

    /// The Workout demo's Pillars with the live demo's Timed sets switch on "Suitcase Carry, 0:45": Upper
    /// Strength · Heavy Pull ends with a weighted carry of 3 × 0:45.
    static func withCarry() throws -> LiveFixture {
        try LiveFixture(
            programs: Program.samplesWithCarry,
            firstDay: "2026-08-03",
            today: "2026-08-20",
            clock: 1_787_234_400  // 2026-08-20T14:00:00Z
        )
    }

    /// The Workout demo's Pillars with the Ankle Protocol in Upper Strength · Heavy Pull's Post-workout too.
    static func withSharedProtocol() throws -> LiveFixture {
        try LiveFixture(
            programs: Program.samplesWithSharedProtocol,
            firstDay: "2026-08-03",
            today: "2026-08-20",
            clock: 1_787_234_400  // 2026-08-20T14:00:00Z
        )
    }

    /// The Workout demo's Pillars with the live demo's Timed sets switch on "Plank, to failure": Upper Strength ·
    /// Heavy Pull ends with a Plank, 3 sets to failure.
    static func withFailure() throws -> LiveFixture {
        try LiveFixture(
            programs: Program.samplesWithFailure,
            firstDay: "2026-08-03",
            today: "2026-08-20",
            clock: 1_787_234_400  // 2026-08-20T14:00:00Z
        )
    }

    /// Ben's own Pillars, started on Sunday 2026-08-02, on that Sunday (Athletic Power & Conditioning: the
    /// SkiErg, the Farmer's Carry and the sprints in a superset).
    static func bensSunday() throws -> LiveFixture {
        try LiveFixture(
            programs: Program.builtIn,
            firstDay: "2026-08-02",
            today: "2026-08-02",
            clock: 1_785_679_200  // 2026-08-02T14:00:00Z
        )
    }

    /// Ben's own Pillars, on its first Tuesday, 2026-08-04 (Run + Hips: the Easy Run, the Copenhagen Plank and the
    /// Hip Mobility Flow).
    static func bensTuesday() throws -> LiveFixture {
        try LiveFixture(
            programs: Program.builtIn,
            firstDay: "2026-08-02",
            today: "2026-08-04",
            clock: 1_785_852_000  // 2026-08-04T14:00:00Z
        )
    }

    /// The app open with no program ever started, and no workout.
    func appWithNoProgram() -> AppModel {
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: programs, storage: store, today: { today.day }, now: { clock.now }, zone: { .gmt })
        let app = AppModel(home: HomeModel(programs: programs), bell: bell)
        self.app = app
        return app
    }

    /// Pillars started, and the app open on it with no workout yet. `presence` is the lock-screen card's plug.
    func app(_ storage: (any AppStorage)? = nil, presence: any WorkoutPresence = NoPresence()) throws -> AppModel {
        try store.startRun(of: "pillars", on: try #require(Day(iso: firstDay)))
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: programs,
            storage: storage ?? store,
            today: { today.day },
            now: { clock.now },
            zone: { .gmt }
        )
        let app = AppModel(home: HomeModel(programs: programs), bell: bell, presence: presence)
        self.app = app
        return app
    }

    /// Starts Pillars and today's session through the Workout tab.
    func started(_ storage: (any AppStorage)? = nil, presence: any WorkoutPresence = NoPresence()) throws -> (
        AppModel, LiveWorkoutModel
    ) {
        let app = try app(storage, presence: presence)
        app.workout.start()
        return (app, try #require(app.workout.live))
    }

    /// The app launched again on the same store, as after a kill: the workout in progress, as stored.
    func reopened(presence: any WorkoutPresence = NoPresence()) throws -> LiveWorkoutModel {
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: programs, storage: store, today: { today.day }, now: { clock.now }, zone: { .gmt })
        let app = AppModel(home: HomeModel(programs: programs), bell: bell, presence: presence)
        self.app = app
        return try #require(app.workout.live)
    }

    /// The same session finished the week before, holding `sets` (an exercise's, by set number) and `ratings`.
    func lastWeek(_ sets: [String: [Int: SetValues]], ratings: [String: Int] = [:]) throws {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let before = clock.now.addingTimeInterval(-7 * 86_400)
        try store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: before, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try store.logSet(exerciseID: id, number: number, values: set, at: before, in: .gmt)
            }
        }
        for (id, rpe) in ratings { try store.rate(exerciseID: id, rpe: rpe) }
        try store.finishWorkout(at: before.addingTimeInterval(3600))
    }
}
