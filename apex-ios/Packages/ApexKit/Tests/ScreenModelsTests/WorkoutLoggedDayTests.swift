import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// What else was logged on the day the Workout tab shows: a card under the day card, one row per thing (workout-
/// decisions 5b and 10a, Locked; the Workout demo's `alsoTitle`). Against the real store in memory: the demo's
/// Pillars, started on Monday 2026-08-03, seen on Wednesday 2026-08-19, its rest day, unless a test says another.
struct WorkoutLoggedDayTests {
    private struct NotAWeek: Error {}
    private let store: Store
    private let today = Today("2026-08-19")
    private static let highID = "FFFFFFFF-FFFF-4FFF-BFFF-FFFFFFFFFFFF"
    private static let lowID = "00000000-0000-4000-8000-000000000000"

    init() throws {
        store = try Store.ticking(from: Date(timeIntervalSince1970: 1_786_000_000))
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    private func app() -> AppModel {
        let today = today
        return AppModel(
            home: HomeModel(
                programs: ProgramsModel(
                    programs: Program.samples, storage: store, today: { today.day }, now: { .now }, zone: { .gmt })))
    }

    private func week(of model: WorkoutModel) throws -> WorkoutWeek {
        guard case .loaded(let content) = model.content, case .week(let week) = content.body else { throw NotAWeek() }
        return week
    }

    /// A run of `miles` over `minutes` on `iso`, logged a minute after whatever was saved before it (`ticking`).
    @discardableResult
    private func run(on iso: String, miles: Double = 3.4, minutes: Int = 32, id: UUID = UUID()) throws -> LoggedRun {
        let run = LoggedRun(
            id: id, day: try day(iso), meters: Measures.meters(miles, in: .miles), seconds: minutes * 60)
        try store.saveRun(run)
        return run
    }

    /// Week 3's `session` done, started at `time` (UTC) on `iso` and taking `minutes`.
    private func workout(_ session: String, on iso: String, at time: String, minutes: Int) throws {
        let start = try #require(ISO8601DateFormatter().date(from: "\(iso)T\(time):00Z"))
        try store.startWorkout(week: 3, sessionID: session, at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(Double(minutes) * 60))
    }

    /// The mock (workout.restDay): a run on today's rest day is a row of Logged today, under the rest day's card:
    /// its kind, how long, and how far with the unit apart.
    @Test func aRunOnTodaysRestDayIsLoggedToday() throws {
        let run = try run(on: "2026-08-19")

        let week = try week(of: app().workout)

        guard case .rest = week.card else {
            Issue.record("Today is not a rest day: \(week.card)")
            return
        }
        #expect(
            week.logged
                == LoggedDay(
                    title: "Logged today",
                    rows: [LoggedRow(opens: .run(run.id), name: "Run", line: "32 min", amount: "3.4", unit: "mi")]))
    }

    /// A day with nothing logged on it has no card (workout-decisions 4a: "nothing under it").
    @Test func aDayWithNothingLoggedHasNoCard() throws {
        try run(on: "2026-08-18")

        let workout = app().workout

        #expect(try week(of: workout).logged == nil)
        workout.pick(try day("2026-08-16"))
        #expect(try week(of: workout).logged == nil)
    }

    /// Another day than today says "that day" (the demo's `alsoTitle`).
    @Test func anotherDaysRunIsLoggedThatDay() throws {
        try run(on: "2026-08-16", miles: 5.2, minutes: 51)
        let workout = app().workout

        workout.pick(try day("2026-08-16"))

        let logged = try #require(try week(of: workout).logged)
        #expect(logged.title == "Logged that day")
        #expect(logged.rows.map(\.line) == ["51 min"])
        #expect(logged.rows.map(\.amount) == ["5.2"])
    }

    /// Another day's session done on the day shown is a row too, above the runs: its name, the day it was planned
    /// for, when and how long (the demo's "Monday's session · 7:02 AM · 1 h 23 m"). It opens its Session detail.
    @Test func anotherSessionDoneThatDayIsARowThatOpensIt() throws {
        try run(on: "2026-08-19")
        try workout("lower-strength-squat", on: "2026-08-19", at: "07:02", minutes: 83)
        let workout = app().workout

        let rows = try #require(try week(of: workout).logged).rows

        #expect(rows.map(\.name) == ["Lower Strength · Squat", "Run"])
        #expect(rows.first?.line == "Monday’s session · 7:02\u{202F}AM · 1 h 23 m")
        #expect(rows.first?.amount == nil)
        let first = try #require(rows.first)
        workout.open(first)
        guard case .sessionDetail(let detail) = workout.path.last, case .session(let id) = first.opens else {
            Issue.record("The row did not open its Session detail: \(workout.path)")
            return
        }
        #expect(detail.id == id)
    }

    /// A run's row opens the run, as a run's own row in History does: the Run tab's detail sheet, over the tab.
    @Test func aRunsRowOpensTheRun() throws {
        let run = try run(on: "2026-08-19")
        let app = app()
        let row = try #require(try week(of: app.workout).logged?.rows.first)

        app.workout.open(row)

        #expect(app.run.detail?.id == run.id)
    }

    /// A session's day shows what else was logged on it straight under its card, above the session laid out (owner,
    /// 2026-11-24); a done day says "Also" (10a), and its own workout is never a row of its own card.
    @Test func aSessionsDayLogsTheRestAndADoneDaySaysAlso() throws {
        today.iso = "2026-08-20"
        try run(on: "2026-08-20", miles: 3.1, minutes: 28)
        // Held: the tab reads again through the app, which it holds weakly.
        let app = app()
        let workout = app.workout

        #expect(try week(of: workout).logged?.title == "Logged today")

        try self.workout("upper-strength-heavy-pull", on: "2026-08-20", at: "07:02", minutes: 83)
        workout.appeared()
        let week = try week(of: workout)
        guard case .done = week.card else {
            Issue.record("Today's session is not done: \(week.card)")
            return
        }
        #expect(week.logged?.title == "Also logged today")
        #expect(week.logged?.rows.map(\.name) == ["Run"])
    }

    /// A past day whose own session is done says "Also logged that day" (the demo's `alsoTitle`; not yet confirmed by
    /// Ben), and two runs that day are two rows, oldest first.
    @Test func aPastDoneDayWithTwoRunsIsAlsoLoggedThatDay() throws {
        today.iso = "2026-08-20"
        try workout("lower-strength-squat", on: "2026-08-17", at: "17:30", minutes: 60)
        // The first logged has the higher id, so an order by id alone would put it last (issue 392).
        try run(on: "2026-08-17", miles: 2.0, minutes: 20, id: try #require(UUID(uuidString: Self.highID)))
        try run(on: "2026-08-17", miles: 4.0, minutes: 40, id: try #require(UUID(uuidString: Self.lowID)))
        let workout = app().workout

        workout.pick(try day("2026-08-17"))

        let week = try week(of: workout)
        guard case .done = week.card else {
            Issue.record("Monday's session is not done: \(week.card)")
            return
        }
        #expect(week.logged?.title == "Also logged that day")
        #expect(week.logged?.rows.map(\.amount) == ["2.0", "4.0"])
    }

    /// The distance follows the Distance setting, as everywhere (`Measures`).
    @Test func theDistanceFollowsTheDistanceSetting() throws {
        try run(on: "2026-08-19", miles: 3.1, minutes: 28)
        try store.setDistanceUnit(.kilometers)

        let row = try #require(try week(of: app().workout).logged?.rows.first)

        #expect(row.amount == "5.0")
        #expect(row.unit == "km")
    }
}
