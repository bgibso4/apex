import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's evening card: today's workout of the run, finished (Home Explorations 13c; segment 7's plan, rules taken 5
/// and 6). The run is the demo's Pillars; Thursday 2026-08-20's Upper Strength · Heavy Pull is done in 1 h 23 m
/// with 9 sets logged and two PRs (`LiveFixture.finishedSession()`).
struct HomeEveningTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    @Test func todaysFinishedSessionIsTheEveningCard() throws {
        let id = try fixture.finishedSession()
        let home = home()

        let card = try evening(on: home)

        #expect(card.workoutID == id)
        #expect(card.eyebrow == "✓ Session complete")
        #expect(card.title == "Upper Strength · Heavy Pull")
        #expect(card.date == "Thursday, Aug 20")
        #expect(
            card.stats == [
                SummaryStat([.number("1"), .unit(" h "), .number("23"), .unit(" m")], label: "Time"),
                SummaryStat([.number("9")], label: "Sets"),
                SummaryStat([.number("2")], label: "PRs"),
            ])
    }

    /// "1 PR", as the demo writes it; "0 PRs" and "2 PRs" otherwise.
    @Test func onePRIsWrittenPR() throws {
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek(["barbell-row": [1: row]])
        try finish(["barbell-row": [1: SetValues(pounds: 165, reps: 8)]])

        #expect(try evening(on: home()).stats.last == SummaryStat([.number("1")], label: "PR"))
    }

    /// The whole card opens the workout's Session detail.
    @Test func theCardOpensTheWorkoutsSessionDetail() throws {
        let id = try fixture.finishedSession()
        let home = home()

        home.primary(of: try today(on: home))

        guard case .sessionDetail(let detail) = home.path.last else {
            Issue.record("The evening card opened nothing: \(home.path)")
            return
        }
        #expect(detail.id == id)
    }

    /// Midnight ends it: the next day is that day's card.
    @Test func theNextDayIsNotEvening() throws {
        _ = try fixture.finishedSession()
        fixture.today.iso = "2026-08-21"

        guard case .evening = try today(on: home()) else { return }
        Issue.record("The evening card outlived its day")
    }

    /// A workout finished today of another session leaves today's own, not done, in Today's place.
    @Test func aSessionDatedTodayNotDoneKeepsTheWorkoutCard() throws {
        try fixture.lastWeek([:])
        try finish([:], session: "upper-strength-heavy-push")

        guard case .workout(let card) = try today(on: home()) else {
            Issue.record("Today's session, not done, lost its card: \(home().program)")
            return
        }
        #expect(card.title == "Upper Strength · Heavy Pull")
    }

    /// Done ahead on a day the run plans nothing: that day is still its evening.
    @Test func aWorkoutFinishedOnARestDayIsTheEveningCard() throws {
        _ = try fixture.finishedSession()
        let home = home()
        fixture.today.iso = "2026-08-19"
        fixture.clock.now = fixture.clock.now.addingTimeInterval(-86_400)
        home.refresh()
        guard case .rest = try today(on: home) else {
            Issue.record("2026-08-19 is not a rest day: \(home.program)")
            return
        }
        try finish([:], session: "upper-strength-heavy-push")
        home.refresh()

        #expect(try evening(on: home).title == "Upper Strength · Heavy Push")
    }

    /// A paused run is paused before it is anything else.
    @Test func aPausedRunIsPausedWhateverWasFinished() throws {
        _ = try fixture.finishedSession()
        try fixture.store.pauseRun(on: try #require(Day(iso: "2026-08-20")))

        guard case .paused = try today(on: home()) else {
            Issue.record("A paused run shows another card: \(home().program)")
            return
        }
    }

    /// The finished workouts' history is read only for the card: a read of it that fails is a failure, never a
    /// day with nothing done.
    @Test func aHistoryReadThatFailsIsAFailure() throws {
        _ = try fixture.finishedSession()
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .failed = home(storage).program else {
            Issue.record("A failed read showed a card")
            return
        }
    }

    /// With nothing finished today the history is not read at all.
    @Test func withNothingFinishedTodayTheHistoryIsNotRead() throws {
        try fixture.lastWeek([:])
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .workout = try today(on: home(storage)) else {
            Issue.record("Today is not its workout: \(home(storage).program)")
            return
        }
    }

    /// A failed read takes the run off the model too, not only off the screen: nothing acts on what could not be read
    /// (the review of #211).
    @Test func aHistoryReadThatFailsLeavesNoRunToActOn() throws {
        _ = try fixture.finishedSession()
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        #expect(home(storage).programs.overview(browse: {}, changed: {}) == nil)
    }

    /// An old run of a program this build lacks costs the card, never Home: the card is context, as the ended run's
    /// line is (AGENTS.md, "Data").
    @Test func aWorkoutOfAProgramThisBuildLacksLeavesOutOnlyTheCard() throws {
        try fixture.store.startRun(of: "gone", on: try #require(Day(iso: "2026-07-01")))
        try fixture.store.startWorkout(
            week: 1, sessionID: "gone-session", at: fixture.clock.now.addingTimeInterval(-40 * 86_400), in: .gmt)
        try fixture.store.finishWorkout(at: fixture.clock.now.addingTimeInterval(-40 * 86_400 + 3_600))
        _ = try fixture.finishedSession()

        guard case .workout = try today(on: home()) else {
            Issue.record("Home is not today's card: \(home().program)")
            return
        }
    }

    /// While a workout is open Resume holds Today's place, so the history is not read on each set's write.
    @Test func whileAWorkoutIsOpenTheHistoryIsNotRead() throws {
        _ = try fixture.finishedSession()
        try fixture.store.startWorkout(
            week: 3, sessionID: "upper-strength-heavy-push", at: fixture.clock.now.addingTimeInterval(3_600), in: .gmt)
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .resume = try today(on: home(storage)) else {
            Issue.record("Today is not Resume: \(home(storage).program)")
            return
        }
    }

    /// Two finished today: the later one.
    @Test func ofTwoFinishedTodayTheLaterIsShown() throws {
        _ = try fixture.finishedSession()
        fixture.clock.now = fixture.clock.now.addingTimeInterval(2 * 3_600)
        try finish([:], session: "upper-strength-heavy-push")

        #expect(try evening(on: home()).title == "Upper Strength · Heavy Push")
    }

    /// The card fades in over the card before it, as Today's other states do.
    @Test func theEveningCardIsATopCardOfItsOwn() throws {
        _ = try fixture.finishedSession()

        #expect(home().topCard == .evening("pillars"))
    }

    /// Starts and finishes `session` of week 3 now with `sets` logged, the run already started.
    private func finish(_ sets: [String: [Int: SetValues]], session: String = "upper-strength-heavy-pull") throws {
        let start = fixture.clock.now
        try fixture.store.startWorkout(week: 3, sessionID: session, at: start, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try fixture.store.logSet(exerciseID: id, number: number, values: set, at: start, in: .gmt)
            }
        }
        try fixture.store.finishWorkout(at: start.addingTimeInterval(54 * 60))
    }

    /// Home over the fixture's store, the run already started by its workouts.
    private func home(_ storage: (any AppStorage)? = nil) -> HomeModel {
        let today = fixture.today
        let clock = fixture.clock
        return HomeModel(
            programs: ProgramsModel(
                programs: Program.samples,
                storage: storage ?? fixture.store,
                today: { today.day },
                now: { clock.now },
                zone: { .gmt }
            ))
    }

    private func today(on home: HomeModel) throws -> TodayCard {
        guard case .loaded(.active(let run)) = home.program else { throw NoRun(program: "\(home.program)") }
        return run.today
    }

    private func evening(on home: HomeModel) throws -> EveningCard {
        guard case .evening(let card) = try today(on: home) else { throw NoRun(program: "\(home.program)") }
        return card
    }

    private struct NoRun: Error {
        let program: String
    }
}
