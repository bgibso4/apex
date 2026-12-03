import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's next-day pain check-in about a run (home-decisions turn 22, Locked: "run pain only ... program-
/// independent"; Ben, 2026-12-03: "runs only, starting now"; plan 2026-12-03-run-check-in): the card above Today
/// on the day after the newest logged run's day and the day after that, while its Pain after is not given, its
/// sheet, Save (that run's Pain after) and Not now. It is Thursday 20 August, as the demo's clock reads; the demo's
/// run is Tuesday 18 August's, 3.4 mi in 32 min.
struct HomeCheckInTests {
    private let store: Store
    private let today = Today("2026-08-20")
    private static let thursday = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-02")))
    }

    /// Logs the demo's run, 3.4 mi in 32 min 10 s, on `day`.
    @discardableResult
    private func logRun(
        on day: String = "2026-08-18", seconds: Int = 32 * 60 + 10, painAfter: Int? = nil
    ) throws -> LoggedRun {
        let run = LoggedRun(
            day: try #require(Day(iso: day)),
            meters: Measures.meters(3.4, in: .miles),
            seconds: seconds,
            painDuring: 2,
            painAfter: painAfter,
            rpe: 7,
            note: "Easy"
        )
        try store.saveRun(run)
        return run
    }

    private func home(storage: (any AppStorage)? = nil) -> HomeModel {
        let today = today
        return HomeModel(
            programs: ProgramsModel(
                programs: Program.samples,
                storage: storage ?? store,
                today: { today.day },
                now: { Self.thursday },
                zone: { .gmt }
            ))
    }

    private func card(_ home: HomeModel) throws -> CheckInCard {
        guard case .loaded(let card?) = home.checkIn.card else {
            Issue.record("No check-in card: \(home.checkIn.card)")
            throw CancellationError()
        }
        return card
    }

    private func painAfter(_ run: LoggedRun) throws -> Int? {
        try store.loggedRuns().first { $0.id == run.id }?.painAfter
    }

    /// The demo's words: "Tue’s run · 32 min · 3.4 mi", "Check-in · Run 2 days ago", "Tue, Aug 18 · 32 min · 3.4 mi".
    @Test func theNewestRunIsAsked() throws {
        let run = try logRun()
        let card = try card(home())

        #expect(card.runID == run.id)
        #expect(card.eyebrow == "Check-in due")
        #expect(card.title == "How’s the pain today?")
        #expect(card.context == "Tue’s run · 32 min · 3.4 mi")
        #expect(card.sheetEyebrow == "Check-in · Run 2 days ago")
        #expect(card.sheetContext == "Tue, Aug 18 · 32 min · 3.4 mi")
    }

    /// The sheet's words, the scale's among them, from the one scale (`PainCheckIn.scale`).
    @Test func theSheetsWords() throws {
        try logRun()
        let card = try card(home())

        #expect(card.outOf == "/ 10")
        #expect(card.unpicked == "–")
        #expect(card.lowEnd == "0 · none")
        #expect(card.highEnd == "10 · worst")
        #expect(card.save == "Save")
        #expect(card.notNow == "Not now")
    }

    /// Settings' Pain check-in switched off: Home never shows the check-in (the notifications brief, 2026-12-03).
    @Test func withPainCheckInOffThereIsNoCard() throws {
        try logRun()
        try store.setPainCheckIn(false)

        #expect(home().checkIn.card == .loaded(nil))
    }

    /// Switched on again, the run still waiting is asked.
    @Test func switchedOnAgainTheRunIsAsked() throws {
        let run = try logRun()
        try store.setPainCheckIn(false)
        try store.setPainCheckIn(true)

        #expect(try card(home()).runID == run.id)
    }

    @Test func withNoRunThereIsNoCard() {
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// A run has a day and no time, so the window is by calendar days: the day after its day and the day after that
    /// (the demo asks on Thursday about Tuesday's run). Never on its own day, as the run's sheet offers no Pain after.
    @Test func itIsAskedTheDayAfterAndTheDayAfterThat() throws {
        try logRun()
        today.iso = "2026-08-18"
        #expect(home().checkIn.card == .loaded(nil))
        today.iso = "2026-08-19"
        #expect(try card(home()).sheetEyebrow == "Check-in · Run yesterday")
        today.iso = "2026-08-20"
        #expect(try card(home()).sheetEyebrow == "Check-in · Run 2 days ago")
        today.iso = "2026-08-21"
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// The distance follows the Distance setting (`Measures`); the time is said as Workout complete says one.
    @Test func theDistanceFollowsTheSettingAndALongRunSaysItsHours() throws {
        try logRun(seconds: 65 * 60 + 20)
        try store.setDistanceUnit(.kilometers)

        #expect(try card(home()).context == "Tue’s run · 1 h 5 m · 5.5 km")
    }

    /// Ben, 2026-12-03: "runs only, starting now". A finished workout is never asked about.
    @Test func aFinishedWorkoutIsNotAsked() throws {
        let tuesday = Date(timeIntervalSince1970: 1_787_074_200)  // 2026-08-18T17:30:00Z
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-push", at: tuesday, in: .gmt)
        try store.finishWorkout(at: tuesday.addingTimeInterval(32 * 60))

        #expect(home().checkIn.card == .loaded(nil))
    }

    /// "No delayed rating" (turn 22): a run whose Pain after is given, on its sheet or here, is not asked.
    @Test func aRunWithItsPainAfterIsNotAsked() throws {
        try logRun(painAfter: 1)
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// Only the newest run is asked: a newer one supersedes the one before it, even unanswered and not yet due.
    @Test func aNewerRunSupersedesIt() throws {
        try logRun()
        try logRun(on: "2026-08-20")
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// Program-independent: with the program paused and after it ended, it is asked.
    @Test func itIsAskedWhateverTheProgram() throws {
        try logRun()
        try store.pauseRun(on: today.day)
        #expect(try card(home()).context == "Tue’s run · 32 min · 3.4 mi")
        try store.endRun(on: today.day)
        #expect(try card(home()).context == "Tue’s run · 32 min · 3.4 mi")
    }

    @Test func theCardOpensTheSheetWithNothingPicked() throws {
        try logRun()
        let home = home()
        home.checkIn.pick(7)
        home.checkIn.ask()
        #expect(home.checkIn.asking == (try card(home)))
        #expect(home.checkIn.pain == nil)
        #expect(!home.checkIn.canSave)
    }

    @Test func aPickIsHeldTo0Through10() throws {
        try logRun()
        let checkIn = home().checkIn
        checkIn.ask()
        checkIn.pick(4)
        #expect(checkIn.pain == 4)
        #expect(checkIn.canSave)
        checkIn.pick(14)
        #expect(checkIn.pain == 10)
        checkIn.pick(-2)
        #expect(checkIn.pain == 0)
    }

    /// Save does nothing until a value is picked.
    @Test func saveWithNothingPickedDoesNothing() throws {
        let run = try logRun()
        let home = home()
        home.checkIn.ask()
        home.checkIn.save()
        #expect(home.checkIn.asking != nil)
        #expect(try painAfter(run) == nil)
    }

    /// Save keeps the value as the run's Pain after, the same field the run's sheet writes, and changes nothing else
    /// of the run; the sheet closes and the card goes.
    @Test func saveKeepsTheAnswerAsTheRunsPainAfter() throws {
        var run = try logRun()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(3)
        home.checkIn.save()

        run.painAfter = 3
        #expect(try store.loggedRuns() == [run])
        #expect(home.checkIn.asking == nil)
        #expect(home.checkIn.card == .loaded(nil))
        #expect(home.checkIn.failure == nil)
        // The success haptic's trigger (APEX README, Haptics: "saving the check-in").
        #expect(home.checkIn.saves == 1)
    }

    /// Only a Save that was written counts: not one with nothing picked, not Not now, not one that failed.
    @Test func onlyAWrittenSaveCounts() throws {
        try logRun()
        let home = home(storage: FailingStorage(store, failsWrites: true))
        home.checkIn.ask()
        home.checkIn.save()
        home.checkIn.pick(3)
        home.checkIn.save()
        home.checkIn.notNow()
        #expect(home.checkIn.saves == 0)
    }

    /// Save reads the run again, so an edit made on its sheet while the check-in was open is kept.
    @Test func saveKeepsAnEditMadeMeanwhile() throws {
        var run = try logRun()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(3)
        run.note = "Hills"
        try store.saveRun(run)
        home.checkIn.save()

        run.painAfter = 3
        #expect(try store.loggedRuns() == [run])
    }

    /// A run deleted while its check-in was open: Save writes nothing and brings nothing back, the sheet closes and
    /// it is not counted as saved (no haptic).
    @Test func saveOnARunDeletedMeanwhileWritesNothingAndIsNotCounted() throws {
        let run = try logRun()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(3)
        try store.deleteRun(run.id)
        home.checkIn.save()

        #expect(try store.loggedRuns().isEmpty)
        #expect(home.checkIn.asking == nil)
        #expect(home.checkIn.card == .loaded(nil))
        #expect(home.checkIn.saves == 0)
        #expect(home.checkIn.failure == nil)
    }

    /// A read that finds nothing due closes a sheet left open: there is nothing to answer.
    @Test func aRefreshThatTakesTheCardAwayClosesTheSheet() throws {
        try logRun()
        let home = home()
        home.checkIn.ask()
        today.iso = "2026-08-21"
        home.refresh()
        #expect(home.checkIn.card == .loaded(nil))
        #expect(home.checkIn.asking == nil)
    }

    @Test func notNowClosesTheSheetAndTheCardStays() throws {
        let run = try logRun()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(5)
        home.checkIn.notNow()

        #expect(home.checkIn.asking == nil)
        #expect(try painAfter(run) == nil)
        #expect(try card(home).context == "Tue’s run · 32 min · 3.4 mi")
    }

    /// A write that fails is said, and the sheet and the card stay.
    @Test func aSaveThatFailsIsSaid() throws {
        try logRun()
        let home = home(storage: FailingStorage(store, failsWrites: true))
        home.checkIn.ask()
        home.checkIn.pick(3)
        home.checkIn.save()

        #expect(home.checkIn.failure != nil)
        #expect(home.checkIn.failureTitle == "Could not save the check-in")
        #expect(home.checkIn.asking != nil)
        #expect(try card(home).context == "Tue’s run · 32 min · 3.4 mi")
    }

    /// A read that fails is Home's failure: never passed off as nothing due.
    @Test func aReadThatFailsIsHomesFailure() throws {
        try logRun()
        let storage = FailingStorage(store)
        storage.failsRunsRead = true
        let home = home(storage: storage)

        guard case .failed = home.checkIn.card, case .failed = home.program else {
            Issue.record("The failed read was not shown: \(home.checkIn.card), \(home.program)")
            return
        }
        #expect(home.topCard == .failed)
    }

    /// Home reads again on refresh: a Pain after given on the run's own sheet (Edit run), or the run deleted, takes
    /// the card away.
    @Test func refreshReadsAgain() throws {
        var run = try logRun()
        let home = home()
        _ = try card(home)
        run.painAfter = 2
        try store.saveRun(run)
        home.refresh()
        #expect(home.checkIn.card == .loaded(nil))

        let other = try logRun(on: "2026-08-19")
        home.refresh()
        #expect(try card(home).runID == other.id)
        try store.deleteRun(other.id)
        home.refresh()
        #expect(home.checkIn.card == .loaded(nil))
    }
}
