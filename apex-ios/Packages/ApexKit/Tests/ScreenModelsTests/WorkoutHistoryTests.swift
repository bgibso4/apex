import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// History from the Workout tab's bar button (Ben, 2026-12-01: "top right of the workout home page should have it
/// too since there is nothing up there right now"), against the real store in memory.
struct WorkoutHistoryTests {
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

    private func count(_ history: HistoryModel) throws -> Int {
        guard case .loaded(let entries) = history.entries else { throw Unexpected() }
        return entries.count
    }

    @Test func theButtonPushesHistory() throws {
        let workout = try app().workout
        #expect(workout.history == nil)

        workout.openHistory()

        let history = try #require(workout.history)
        #expect(try count(history) == 0)
    }

    /// Home's Start Workout and Preview session land on today, past History left open on the tab (home-decisions
    /// 4c), as they land past Workout complete.
    @Test func homeSendingTheTabToTodayClosesHistory() throws {
        let workout = try app().workout
        workout.openHistory()

        workout.showToday()

        #expect(workout.history == nil)
    }

    /// A write while History is open on the tab is read when it is next shown, as Home's History does.
    @Test func historyOpenOnTheTabReadsAgainAfterAWrite() throws {
        let app = try app()
        app.workout.openHistory()
        let history = try #require(app.workout.history)
        let start = Date(timeIntervalSince1970: 1_787_000_000)
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))

        app.refresh()
        history.appear()

        #expect(try count(history) == 1)
    }
}
