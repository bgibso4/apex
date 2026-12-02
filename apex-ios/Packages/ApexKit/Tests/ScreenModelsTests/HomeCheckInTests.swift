import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's next-day pain check-in (home-decisions turns 21, 22, 29b; the Home demo's check-in): the card above
/// Today from 18 h to 48 h after the latest finished workout while it has no answer, its sheet, Save and Not now.
/// The run is the sample Pillars from Sunday 2 August; Tuesday 18 August's Upper Strength · Heavy Push is done at
/// 5:30 pm UTC in 32 minutes, and it is now Thursday 20 August at 7:52 am, as the demo's clock reads.
struct HomeCheckInTests {
    private let store: Store
    private let today = Today("2026-08-20")
    private let clock: Clock
    private static let tuesday = Date(timeIntervalSince1970: 1_787_074_200)  // 2026-08-18T17:30:00Z
    private static let thursday = Date(timeIntervalSince1970: 1_787_212_320)  // 2026-08-20T07:52:00Z
    private static let hour: TimeInterval = 3600

    final class Clock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    init() throws {
        store = try Store(.inMemory)
        clock = Clock(Self.thursday)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-02")))
    }

    private func finishTuesday(in zone: TimeZone = .gmt) throws {
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-push", at: Self.tuesday, in: zone)
        try store.finishWorkout(at: Self.tuesday.addingTimeInterval(32 * 60))
    }

    private func home(storage: (any AppStorage)? = nil, programs: [Program] = Program.samples) -> HomeModel {
        let today = today
        let clock = clock
        return HomeModel(
            programs: ProgramsModel(
                programs: programs,
                storage: storage ?? store,
                today: { today.day },
                now: { clock.now },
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

    @Test func theLatestFinishedWorkoutIsAsked() throws {
        try finishTuesday()
        let card = try card(home())

        #expect(card.eyebrow == "Check-in due")
        #expect(card.title == "How’s the pain today?")
        #expect(card.context == "Tue’s Upper Strength · Heavy Push · 32 min")
        #expect(card.sheetEyebrow == "Check-in · Workout 2 days ago")
        #expect(card.sheetContext == "Tue, Aug 18 · Upper Strength · Heavy Push · 32 min")
    }

    /// The sheet's words, the scale's among them, from the one scale (`PainCheckIn.scale`).
    @Test func theSheetsWords() throws {
        try finishTuesday()
        let card = try card(home())

        #expect(card.outOf == "/ 10")
        #expect(card.unpicked == "–")
        #expect(card.lowEnd == "0 · none")
        #expect(card.highEnd == "10 · worst")
        #expect(card.save == "Save")
        #expect(card.notNow == "Not now")
    }

    @Test func withNoFinishedWorkoutThereIsNoCard() {
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// Due from 18 h after the workout finished (6:02 pm Tuesday) until 48 h.
    @Test func theCardShowsOnlyFrom18HoursUntil48() throws {
        try finishTuesday()
        let finished = Self.tuesday.addingTimeInterval(32 * 60)
        clock.now = finished.addingTimeInterval(18 * Self.hour - 60)
        today.iso = "2026-08-19"
        #expect(home().checkIn.card == .loaded(nil))
        clock.now = finished.addingTimeInterval(18 * Self.hour)
        #expect(try card(home()).sheetEyebrow == "Check-in · Workout yesterday")
        clock.now = finished.addingTimeInterval(48 * Self.hour)
        today.iso = "2026-08-20"
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// The day it counts for is the start's date in its own zone; the eyebrow counts calendar days to today.
    @Test func theDayIsTheWorkoutsOwn() throws {
        try finishTuesday(in: TimeZone(identifier: "Asia/Tokyo") ?? .gmt)  // 2:30 am Wednesday in Tokyo
        let card = try card(home())
        #expect(card.context == "Wed’s Upper Strength · Heavy Push · 32 min")
        #expect(card.sheetEyebrow == "Check-in · Workout yesterday")
    }

    @Test func aWorkoutFinishedTodayIsSaidSo() throws {
        try finishTuesday()
        clock.now = Self.tuesday.addingTimeInterval(19 * Self.hour)
        today.iso = "2026-08-18"
        #expect(try card(home()).sheetEyebrow == "Check-in · Workout today")
    }

    /// Program-independent: with no program active, with the run paused and after it ended, it is asked.
    @Test func itIsAskedWhateverTheRun() throws {
        try finishTuesday()
        try store.pauseRun(on: today.day)
        #expect(try card(home()).context == "Tue’s Upper Strength · Heavy Push · 32 min")
        try store.endRun(on: today.day)
        #expect(try card(home()).context == "Tue’s Upper Strength · Heavy Push · 32 min")
    }

    /// Only the latest is ever asked: a newer finished workout supersedes the one before it, even unanswered.
    @Test func aNewerWorkoutSupersedesIt() throws {
        try finishTuesday()
        try store.startWorkout(
            week: 3, sessionID: "upper-strength-heavy-pull", at: Self.thursday.addingTimeInterval(-3600), in: .gmt)
        try store.finishWorkout(at: Self.thursday.addingTimeInterval(-60))
        #expect(home().checkIn.card == .loaded(nil))
    }

    /// Kept shown while a workout is open: it asks about the last one finished.
    @Test func aWorkoutInProgressKeepsTheCard() throws {
        try finishTuesday()
        try store.startWorkout(week: 3, sessionID: "upper-strength-heavy-pull", at: Self.thursday, in: .gmt)
        #expect(try card(home()).context == "Tue’s Upper Strength · Heavy Push · 32 min")
    }

    @Test func theCardOpensTheSheetWithNothingPicked() throws {
        try finishTuesday()
        let home = home()
        home.checkIn.pick(7)
        home.checkIn.ask()
        #expect(home.checkIn.asking == (try card(home)))
        #expect(home.checkIn.pain == nil)
        #expect(!home.checkIn.canSave)
    }

    @Test func aPickIsHeldTo0Through10() throws {
        try finishTuesday()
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
        try finishTuesday()
        let home = home()
        home.checkIn.ask()
        home.checkIn.save()
        #expect(home.checkIn.asking != nil)
        #expect(try store.latestFinishedWorkout()?.pain == nil)
    }

    @Test func saveKeepsTheAnswerClosesTheSheetAndTheCardGoes() throws {
        try finishTuesday()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(3)
        home.checkIn.save()

        #expect(try store.latestFinishedWorkout()?.pain == 3)
        #expect(home.checkIn.asking == nil)
        #expect(home.checkIn.card == .loaded(nil))
        #expect(home.checkIn.failure == nil)
        // The success haptic's trigger (APEX README, Haptics: "saving the check-in").
        #expect(home.checkIn.saves == 1)
    }

    /// Only a Save that was written counts: not one with nothing picked, not Not now, not one that failed.
    @Test func onlyAWrittenSaveCounts() throws {
        try finishTuesday()
        let storage = FailingStorage(store, failsWrites: true)
        let home = home(storage: storage)
        home.checkIn.ask()
        home.checkIn.save()
        home.checkIn.pick(3)
        home.checkIn.save()
        home.checkIn.notNow()
        #expect(home.checkIn.saves == 0)
    }

    /// A read that finds nothing due closes a sheet left open: there is nothing to answer.
    @Test func aRefreshThatTakesTheCardAwayClosesTheSheet() throws {
        try finishTuesday()
        let home = home()
        home.checkIn.ask()
        clock.now = Self.tuesday.addingTimeInterval(49 * Self.hour)
        home.refresh()
        #expect(home.checkIn.card == .loaded(nil))
        #expect(home.checkIn.asking == nil)
    }

    @Test func notNowClosesTheSheetAndTheCardStays() throws {
        try finishTuesday()
        let home = home()
        home.checkIn.ask()
        home.checkIn.pick(5)
        home.checkIn.notNow()

        #expect(home.checkIn.asking == nil)
        #expect(try store.latestFinishedWorkout()?.pain == nil)
        #expect(try card(home).context == "Tue’s Upper Strength · Heavy Push · 32 min")
    }

    /// A write that fails is said, and the sheet and the card stay.
    @Test func aSaveThatFailsIsSaid() throws {
        try finishTuesday()
        let storage = FailingStorage(store, failsWrites: true)
        let home = home(storage: storage)
        home.checkIn.ask()
        home.checkIn.pick(3)
        home.checkIn.save()

        #expect(home.checkIn.failure != nil)
        #expect(home.checkIn.failureTitle == "Could not save the check-in")
        #expect(home.checkIn.asking != nil)
        #expect(try card(home).context == "Tue’s Upper Strength · Heavy Push · 32 min")
    }

    /// A read that fails is Home's failure: never passed off as nothing due.
    @Test func aReadThatFailsIsHomesFailure() throws {
        try finishTuesday()
        let storage = FailingStorage(store)
        storage.failsCheckInRead = true
        let home = home(storage: storage)

        guard case .failed = home.checkIn.card, case .failed = home.program else {
            Issue.record("The failed read was not shown: \(home.checkIn.card), \(home.program)")
            return
        }
        #expect(home.topCard == .failed)
    }

    /// Home reads again on refresh: an answer written elsewhere takes the card away, a window that opens shows.
    @Test func refreshReadsAgain() throws {
        try finishTuesday()
        clock.now = Self.tuesday
        let home = home()
        #expect(home.checkIn.card == .loaded(nil))
        clock.now = Self.thursday
        home.refresh()
        let id = try #require(try card(home).workoutID)
        try store.ratePain(2, ofWorkout: id, at: Self.thursday, in: .gmt)
        home.refresh()
        #expect(home.checkIn.card == .loaded(nil))
    }

    /// A workout of a program this build lacks costs only the card, logged: Home is not failed for it.
    @Test func aWorkoutOfAProgramThisBuildLacksHasNoCard() throws {
        try finishTuesday()
        let others = Program.samples.filter { $0.id != "pillars" }
        try store.endRun(on: today.day)
        let home = home(programs: others)
        #expect(home.checkIn.card == .loaded(nil))
        guard case .loaded = home.program else {
            Issue.record("Home failed for the check-in's context: \(home.program)")
            return
        }
    }

    /// A workout of a session this build lacks costs only the card, logged: Home is not failed for it.
    @Test func aWorkoutThisBuildCannotNameHasNoCard() throws {
        try store.startWorkout(week: 3, sessionID: "a-session-no-longer-written", at: Self.tuesday, in: .gmt)
        try store.finishWorkout(at: Self.tuesday.addingTimeInterval(32 * 60))
        let home = home()
        #expect(home.checkIn.card == .loaded(nil))
        guard case .loaded = home.program else {
            Issue.record("Home failed for the check-in's context: \(home.program)")
            return
        }
    }
}
