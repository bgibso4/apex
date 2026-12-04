import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Home's This week and the Workout tab's strip are a snapshot of Calendar (APEX README, Week circles): a day with a
/// finished workout is done on all three, whichever run it was of, and never missed. Ben, on the phone, 2026-12-04:
/// "It has no other workouts filled in. But then when you click it and go to the calendar, it has workouts." He had
/// ended one program and started another mid-week. Here: Pillars from Sunday, Aug 16 2026, done Monday to Wednesday
/// and ended Wednesday; Pillars started again that Wednesday, with that day's session not done; today Friday, Aug 21.
struct WeekStripCalendarTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    /// Pillars' session on `weekday`.
    private static func session(on weekday: Weekday) throws -> String {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        return try #require(pillars.sessions.first { $0.weekday == weekday }).id
    }

    private func done(_ session: String, week: Int, on iso: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        let start = try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 7)))
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    private func switchedMidWeek() throws -> AppModel {
        try store.startRun(of: "pillars", on: try Self.day("2026-08-16"))
        try done(try Self.session(on: .monday), week: 1, on: "2026-08-17")
        try done(try Self.session(on: .tuesday), week: 1, on: "2026-08-18")
        try done(try Self.session(on: .wednesday), week: 1, on: "2026-08-19")
        try store.endRun(on: try Self.day("2026-08-19"))
        try store.startRun(of: "pillars", on: try Self.day("2026-08-19"))
        let today = try Self.day("2026-08-21")
        let programs = ProgramsModel(programs: Program.builtIn, storage: store, today: { today })
        return AppModel(home: HomeModel(programs: programs))
    }

    private func calendarDone(_ app: AppModel) throws -> [String: Bool] {
        let today = try Self.day("2026-08-21")
        let model = ProgramsModel(programs: Program.builtIn, storage: store, today: { today }).calendar()
        guard case .loaded(let rows) = model.rows else { throw Unexpected() }
        let cells = rows.flatMap { row -> [CalendarDay] in
            if case .week(let week) = row { week.compactMap(\.self) } else { [] }
        }
        return Dictionary(uniqueKeysWithValues: cells.map { ($0.day.iso, $0.mark == .done) })
    }

    private func homeWeek(_ app: AppModel) throws -> [WeekStripDay] {
        guard case .loaded(.active(let run)) = app.home.program else { throw Unexpected() }
        return run.week
    }

    private func strip(_ app: AppModel) throws -> [WeekStripDay] {
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw Unexpected()
        }
        return week.strip
    }

    /// This week is Calendar's record, day for day. The Workout strip keeps its session meaning (a session done on
    /// another day ticks its own day), but every day Calendar has done is done there too.
    @Test func bothStripsAreDoneWhereCalendarIsDone() throws {
        let app = try switchedMidWeek()
        let calendar = try calendarDone(app)

        for day in try homeWeek(app) {
            #expect((day.mark == .done) == calendar[day.day.iso], "\(day.day.iso)")
        }
        for day in try strip(app) where calendar[day.day.iso] == true {
            #expect(day.mark == .done, "\(day.day.iso)")
        }
        #expect(calendar["2026-08-17"] == true)
        #expect(calendar["2026-08-19"] == true)
    }

    /// Wednesday is the new run's first day, its session not done, but a workout was done that date: never missed.
    @Test func aDayWithAWorkoutOfAnEndedRunIsNeverMissed() throws {
        let app = try switchedMidWeek()

        for strip in [try homeWeek(app), try strip(app)] {
            let wednesday = try #require(strip.first { $0.day.iso == "2026-08-19" })
            #expect(wednesday.mark == .done)
        }
        app.workout.pick(try Self.day("2026-08-19"))
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body,
            case .session(let card, _) = week.card
        else { throw Unexpected() }
        #expect(card.eyebrow == "Wednesday, Aug 19")
    }
}
