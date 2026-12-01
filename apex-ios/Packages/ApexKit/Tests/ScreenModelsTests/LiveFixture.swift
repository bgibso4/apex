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

    /// Starts Pillars and today's session through the Workout tab.
    func started(_ storage: (any AppStorage)? = nil) throws -> (AppModel, LiveWorkoutModel) {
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
        let app = AppModel(home: HomeModel(programs: programs), bell: bell)
        app.workout.start()
        self.app = app
        return (app, try #require(app.workout.live))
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
