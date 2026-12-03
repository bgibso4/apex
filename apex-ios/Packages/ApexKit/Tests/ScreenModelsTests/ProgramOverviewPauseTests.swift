import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Pause program and Resume program on the overview, against the real store in memory, with the overview where
/// the app has it: on Home's path. Home reads the run again after each write and hands it to the overview, so
/// these go through Home.
struct ProgramOverviewPauseTests {
    private let store: Store
    private let clock = Today("2026-08-20")
    /// Every Home a test opened, kept for as long as the test runs: an overview reaches its Home through a weak
    /// reference, as it does in the app, where the app holds Home.
    private let homes = Kept()

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
    }

    /// The menu's Pause program asks first, and until the answer nothing is written.
    @Test func askingToPauseWritesNothing() throws {
        let (_, overview) = try opened()
        #expect(overview.pauseQuestion == nil)

        overview.askToPause()

        #expect(overview.pauseQuestion == PauseQuestion())
        #expect(overview.pauseQuestion?.title == "Pause program?")
        #expect(overview.pauseQuestion?.confirm == "Pause Program")
        #expect(try store.currentRun()?.pauses == [])
        #expect(!overview.isPaused)
        #expect(overview.pausedCard == nil)
    }

    /// Review focus: the pause begins on the day of the tap, which may not be the day the overview was opened.
    /// The overview stays, and opens with the paused card.
    @Test func confirmingPausesTheRunOnTheDayItIs() throws {
        let (home, overview) = try opened()
        overview.askToPause()

        clock.iso = "2026-08-21"
        overview.confirmPause()

        #expect(try store.currentRun()?.pauses == [ProgramPause(pausedOn: try day("2026-08-21"))])
        #expect(overview.pauseQuestion == nil)
        #expect(overview.failure == nil)
        #expect(overview.isPaused)
        #expect(overview.pausedCard?.title == "Since Fri, Aug 21")
        #expect(overview.pausedCard?.line == "Next: Run + Hips")
        #expect(home.path == [.overview(overview)])
    }

    /// The mock's paused overview: the card, the grey week, no last day, and the week's sessions undated from the
    /// one he left off.
    @Test func pausedTheOverviewShowsNothingDatedPastThePause() throws {
        let (_, overview) = try opened()

        overview.askToPause()
        overview.confirmPause()

        #expect(overview.pausedCard?.title == "Since Thu, Aug 20")
        #expect(overview.pausedCard?.line == "Next: Upper Strength · Heavy Pull")
        #expect(overview.card.headline == "Week 3")
        #expect(overview.card.stats.last == Stat(value: "—", label: "Ends"))
        #expect(overview.card.bars.flatMap(\.bars).map(\.fill).prefix(4) == [.done, .done, .paused, .upcoming])
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "—", "—", "—"])
        #expect(overview.content.thisWeekNote == "Dated when you resume")
        #expect(
            overview.content.blockRows.map(\.line) == ["Week 3 of 5 · 0 of 25 sessions", "Weeks 6–9", "Weeks 10–11"])
    }

    /// The note is about the sessions under it: with none of them undated there is nothing to date.
    @Test func theWeekSaysItWillBeDatedOnlyWhileASessionOfItIsNot() throws {
        let (_, overview) = try opened()
        #expect(overview.content.thisWeekNote == "0 of 5 done")

        // Sunday August 23: the week's five sessions are behind it.
        clock.iso = "2026-08-23"
        overview.askToPause()
        overview.confirmPause()

        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(overview.content.thisWeekNote == "0 of 5 done")
        #expect(overview.pausedCard?.line == "Next: Lower Strength · Squat")
    }

    /// Home says the pause too: its Program card's tag, the week's column in the paused grey, and the paused card in Today's
    /// place, which is another card on top, so it fades in.
    @Test func homesCardSaysTheProgramIsPaused() throws {
        let (home, overview) = try opened()
        let before = home.topCard

        overview.askToPause()
        overview.confirmPause()

        guard case .loaded(.active(let paused)) = home.program else {
            Issue.record("Home does not show an active program: \(home.program)")
            return
        }
        #expect(paused.card.tag == "Paused · Week 3 of 11")
        #expect(
            paused.card.blocks.flatMap(\.bars).map(\.fill).prefix(4)
                == [
                    .logged(share: 0, ink: .earned), .logged(share: 0, ink: .earned),
                    .logged(share: 0, ink: .paused), .logged(share: 0, ink: .earned),
                ])
        #expect(before == .program("pillars"))
        #expect(home.topCard == .paused("pillars"))

        overview.resume()
        guard case .loaded(.active(let resumed)) = home.program else { return }
        #expect(resumed.card.tag == "Week 3 of 11")
        #expect(home.topCard == before)
    }

    /// Paused past its last week a run has no week to name: the card's tag says Paused alone.
    @Test func pausedPastItsLastWeekTheCardSaysPausedAlone() throws {
        clock.iso = "2026-10-20"
        let (home, overview) = try opened()

        overview.askToPause()
        overview.confirmPause()

        guard case .loaded(.active(let paused)) = home.program else {
            Issue.record("Home does not show an active program: \(home.program)")
            return
        }
        #expect(paused.card.tag == "Paused")
        #expect(paused.subheader == "Pillars · Paused")
        // Paused comes before finished: Home keeps the way back, and never offers the next program over a pause.
        #expect(home.topCard == .paused("pillars"))
        guard case .paused(let today) = paused.today else {
            Issue.record("Home does not show the paused card past the last week: \(paused.today)")
            return
        }
        #expect(today.title == "Since Tue, Oct 20")
        #expect(today.line == nil)
        #expect(overview.card.headline == "Finished")
        #expect(overview.pausedCard?.line == nil)
    }

    /// Resume program, on the card or in the menu: no question. The card goes, and the rest of the run has its
    /// days again, whole weeks on.
    @Test func resumingBringsTheDatesBackWholeWeeksOn() throws {
        let (home, overview) = try opened()
        overview.askToPause()
        overview.confirmPause()

        clock.iso = "2026-08-25"
        overview.resume()

        #expect(
            try store.currentRun()?.pauses
                == [ProgramPause(pausedOn: try day("2026-08-20"), resumedOn: try day("2026-08-25"))])
        #expect(!overview.isPaused)
        #expect(overview.pausedCard == nil)
        #expect(overview.failure == nil)
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 27", "Fri 28", "Sat 29"])
        #expect(overview.content.thisWeekNote == "0 of 5 done")
        #expect(overview.card.stats.last == Stat(value: "Oct 25", label: "Ends"))
        #expect(home.path == [.overview(overview)])
    }

    /// Review focus: the day changes while paused, and the app comes back from the background. Still paused, in
    /// the same week, since the same day.
    @Test func aRefreshOnALaterDayFindsItStillPaused() throws {
        let (home, overview) = try opened()
        overview.askToPause()
        overview.confirmPause()
        let card = overview.card

        clock.iso = "2026-09-29"
        home.refresh()

        #expect(home.path == [.overview(overview)])
        #expect(overview.pausedCard?.title == "Since Thu, Aug 20")
        #expect(overview.card == card)
    }

    /// Review focus: the app is killed while paused. A new Home over the same database opens the overview paused.
    @Test func anOverviewOpenedOnAPausedRunIsPausedFromTheStart() throws {
        try store.pauseRun(on: try day("2026-08-20"))
        clock.iso = "2026-08-30"

        let (_, overview) = try opened()

        #expect(overview.isPaused)
        #expect(overview.pausedCard?.title == "Since Thu, Aug 20")
        #expect(overview.card.headline == "Week 3")
    }

    /// A sheet that is open when the run is resumed is made again: it would show the dates of before.
    @Test func anOpenSheetFollowsTheResume() throws {
        let (_, overview) = try opened()
        overview.askToPause()
        overview.confirmPause()
        overview.content.open(block: 1)
        #expect(openBlock(of: overview)?.note == nil)
        #expect(openBlock(of: overview)?.rows.first == Stat(value: "6–9", label: "Weeks"))

        clock.iso = "2026-08-25"
        overview.resume()

        #expect(openBlock(of: overview)?.note == "Starts Sep 14")
        #expect(openBlock(of: overview)?.rows.first == Stat(value: "6–9 · Sep 14 – Oct 11", label: "Weeks"))
    }

    /// A pause that cannot be written is said, and nothing is paused.
    @Test func aPauseThatCannotBeWrittenIsSaidAndPausesNothing() throws {
        let storage = FailingStorage(store, failsWrites: true)
        let (home, overview) = try opened(storage)
        overview.askToPause()

        overview.confirmPause()

        #expect(overview.failure == StorageFailure(reason: "Failed()"))
        #expect(overview.failureTitle == "Could not pause Pillars")
        #expect(overview.pauseQuestion == nil)
        #expect(!overview.isPaused)
        #expect(try store.currentRun()?.pauses == [])
        #expect(home.path == [.overview(overview)])
    }

    /// A resume that cannot be written is said, and the run stays paused.
    @Test func aResumeThatCannotBeWrittenIsSaidAndStaysPaused() throws {
        let storage = FailingStorage(store)
        let (_, overview) = try opened(storage)
        overview.askToPause()
        overview.confirmPause()

        storage.failsWrites = true
        overview.resume()

        #expect(overview.failure == StorageFailure(reason: "Failed()"))
        #expect(overview.failureTitle == "Could not resume Pillars")
        #expect(overview.isPaused)
        #expect(try store.currentRun()?.openPause != nil)
    }

    /// The title is the write's that failed last: an end that fails after a pause that failed says "end".
    @Test func theFailuresTitleIsTheWritesThatFailed() throws {
        let storage = FailingStorage(store, failsWrites: true)
        let (_, overview) = try opened(storage)
        overview.askToPause()
        overview.confirmPause()
        overview.failure = nil

        overview.askToEnd()
        overview.confirmEnd()

        #expect(overview.failureTitle == "Could not end Pillars")
    }

    /// The read after a pause fails: the overview goes, and Home shows the failure, never a guess.
    @Test func aReadThatFailsAfterThePauseLeavesHomeWithTheFailure() throws {
        let storage = FailingStorage(store)
        let (home, overview) = try opened(storage)
        overview.askToPause()

        storage.failsReads = true
        overview.confirmPause()

        #expect(home.path.isEmpty)
        #expect(home.program == .failed(StorageFailure(reason: "Failed()")))
        #expect(try store.currentRun()?.openPause != nil)
    }

    /// End program on a paused run: it asks with the week the pause began in, ends the run, and Home says so.
    @Test func aPausedRunCanBeEnded() throws {
        let (home, overview) = try opened()
        overview.askToPause()
        overview.confirmPause()

        clock.iso = "2026-09-01"
        overview.askToEnd()
        #expect(overview.endQuestion?.message == "You’re in week 3 of 11. Your workouts stay in History.")
        overview.confirmEnd()

        // The ended run's summary stands in the overview's place.
        #expect(home.path.count == 1)
        if case .summary = home.path.first {} else { Issue.record("The summary is not in its place: \(home.path)") }
        #expect(home.program.map(\.endedLine) == .loaded("Pillars ended Sep 1"))
        #expect(try store.currentRun() == nil)
    }

    /// Home, with the overview of the active program open on its path. `storage` stands in for the store when a
    /// read or a write must fail.
    private func opened(_ storage: (any AppStorage)? = nil) throws -> (HomeModel, ProgramOverviewModel) {
        let clock = clock
        let home = HomeModel(
            programs: ProgramsModel(programs: Program.samples, storage: storage ?? store) { clock.day })
        homes.all.append(home)
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NotOpened() }
        return (home, overview)
    }

    private struct NotOpened: Error {}

    private final class Kept {
        var all: [HomeModel] = []
    }

    /// The block's sheet the overview has open. Nil when it has none, or another.
    private func openBlock(of overview: ProgramOverviewModel) -> BlockPlan? {
        guard case .block(let plan) = overview.content.sheet else { return nil }
        return plan
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
