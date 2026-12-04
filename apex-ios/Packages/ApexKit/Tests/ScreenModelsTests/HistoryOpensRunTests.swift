import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A run's own row in History opens the run (audit NEW 3; plan 2026-12-03-runs-everywhere, task 6): the Run tab's
/// detail sheet, presented once at the app's root, so History on Home's path and on the Workout tab's opens the same
/// sheet the Run tab does, without leaving the tab he is on. What the sheet wrote shows on History once it has gone.
@MainActor struct HistoryOpensRunTests {
    private struct Unexpected: Error {}

    private let bell = StorageBell()
    private let store: Store
    private let app: AppModel
    private let run: LoggedRun

    init() throws {
        store = try Store(.inMemory, bell: bell)
        let today = try #require(Day(iso: "2026-08-20"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        app = AppModel(home: HomeModel(programs: programs), bell: bell)
        run = LoggedRun(day: try #require(Day(iso: "2026-08-17")), meters: 5_000, seconds: 28 * 60)
        try store.saveRun(run)
    }

    /// History, pushed over Home.
    private func homeHistory() throws -> HistoryModel {
        app.home.openHistory()
        guard case .history(let history)? = app.home.path.last else { throw Unexpected() }
        return history
    }

    private func runRow(_ history: HistoryModel) throws -> HistoryRow {
        guard case .groups(let groups) = history.content else { throw Unexpected() }
        return try #require(groups.flatMap(\.cards).flatMap(\.rows).first { $0.title == "Run" })
    }

    /// The sheet the root presents has gone, as its `onDismiss` says.
    private func sheetGoes() {
        app.run.detail = nil
        app.run.logging = nil
        app.run.sheetClosed()
    }

    @Test func aRunRowOpensItsRunsDetailWhereHeIs() throws {
        let history = try homeHistory()

        history.open(try runRow(history))

        #expect(app.run.detail?.id == run.id)
        #expect(app.selectedTab == .home)
    }

    @Test func theWorkoutTabsHistoryOpensItToo() throws {
        app.workout.openHistory()
        guard case .history(let history)? = app.workout.path.last else { throw Unexpected() }

        history.open(try runRow(history))

        #expect(app.run.detail?.id == run.id)
    }

    /// The Run tab never shown: its runs are read, then the run opened.
    @Test func showReadsAModelNeverShownThenOpens() throws {
        #expect(app.run.page == nil)

        app.run.show(run.id) {}

        #expect(app.run.page != nil)
        #expect(app.run.detail?.id == run.id)
    }

    /// Delete run from the sheet: once it has gone, History is read again, without the row.
    @Test func aRunDeletedThereLeavesHistoryOnceTheSheetHasGone() throws {
        let history = try homeHistory()
        history.open(try runRow(history))

        app.run.delete()
        sheetGoes()

        // The store held that run alone.
        #expect(history.content == .noHistory)
    }

    /// A run that is not there opens nothing, and whoever asked is never told: a later sheet of the tab's own is not
    /// theirs.
    @Test func aRunNotThereOpensNothingAndTellsNoOne() throws {
        var closings = 0
        app.run.show(UUID()) { closings += 1 }
        #expect(app.run.detail == nil)

        app.run.openLog()
        sheetGoes()

        #expect(closings == 0)
    }

    /// Edit run takes the detail's place: whoever opened the run hears once, when the Log sheet has gone too.
    @Test func anEditShowsOnHistoryOnceTheLastSheetHasGone() throws {
        var closings = 0
        app.run.show(run.id) { closings += 1 }

        app.run.edit()
        app.run.sheetClosed()  // the detail's sheet gone, Edit run's up
        #expect(closings == 0)

        let form = try #require(app.run.logging)
        form.save()
        sheetGoes()

        #expect(closings == 1)
    }
}
