import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Calendar from Home's This week card (calendar-decisions, "Inherited from Home": "Tapping the This week card on
/// Home opens Calendar"), and History from Calendar's History button (Locked "History list"), against the real
/// store in memory.
struct HomeCalendarTests {
    private struct Unexpected: Error {}
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private func app() throws -> AppModel {
        let today = today
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        return AppModel(
            home: HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today.day }))
    }

    private func finishAWorkout() throws {
        let start = Date(timeIntervalSince1970: 1_787_000_000)
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    @Test func thisWeekOpensCalendar() throws {
        let home = try app().home

        home.openCalendar()

        guard case .calendar(let calendar) = try #require(home.path.last) else { throw Unexpected() }
        #expect(calendar.title == "August 2026")
        #expect(home.path.count == 1)
    }

    @Test func calendarsHistoryButtonPushesHistoryOverIt() throws {
        let home = try app().home
        try finishAWorkout()
        home.openCalendar()
        guard case .calendar(let calendar) = try #require(home.path.last) else { throw Unexpected() }

        calendar.openHistory()

        #expect(home.path.count == 2)
        guard case .history(let history) = try #require(home.path.last), case .groups(let groups) = history.content,
            let row = groups.first?.cards.first?.rows.first
        else { throw Unexpected() }
        history.open(row)
        guard case .sessionDetail = try #require(home.path.last) else { throw Unexpected() }
    }

    /// A write while Calendar is open under Home is read when it is next shown, as History's is.
    @Test func calendarOpenOnHomeReadsAgainAfterAWrite() throws {
        let app = try app()
        app.home.openCalendar()
        guard case .calendar(let calendar) = try #require(app.home.path.last),
            case .loaded(let before) = calendar.rows
        else { throw Unexpected() }
        try finishAWorkout()

        app.refresh()
        calendar.appear()

        guard case .loaded(let after) = calendar.rows else { throw Unexpected() }
        #expect(after != before)
    }
}
