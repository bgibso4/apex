import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary (design/export/app/summary.dc.html, summaryEnded.dc.html; summary-decisions, the Locked
/// table; plan 2026-12-02-program-summary, 15a): its top card, Main lifts and Adherence, opened from Home's
/// program-complete card, from Home's ended card, and by End program. The run is the sample Pillars, eleven weeks
/// from Monday 2026-08-03 to Sunday 2026-10-18, five sessions a week, seen on Monday 2026-10-19 unless a test says
/// otherwise.
struct ProgramSummaryTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    // MARK: - Top card

    /// The hero is sessions done of those the run plans; the dates are the run's; the bar and Adherence · PRs · Best
    /// streak are Home's celebration card's, never counted again.
    @Test func theTopCardIsTheRunsSessionsBarAndStats() throws {
        try doAll(ofWeek: 1)
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(160, 8)]])
        try done(week: 3, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(165, 8)]])
        let home = home()
        guard case .loaded(.active(let run)) = home.program, let celebration = run.celebration else {
            Issue.record("No celebration card: \(home.program)")
            return
        }

        let top = try summary(on: home).top

        #expect(top.dates == "Aug 3 – Oct 18")
        #expect(top.done == 7)
        #expect(top.planned == 55)
        #expect(top.blocks == celebration.blocks)
        #expect(top.stats == celebration.stats)
    }

    /// Ended early (summaryEnded): "· Ended" after its last day, the bar and adherence up to that day.
    @Test func anEndedRunsTopCardSaysWhenItEnded() throws {
        fixture.today.iso = "2026-08-20"
        try done(week: 1, session: "lower-strength-squat")
        try fixture.store.endRun(on: fixture.today.day)
        fixture.today.iso = "2026-08-22"

        let top = try summary(on: home()).top

        #expect(top.dates == "Aug 3 – Aug 20 · Ended")
        #expect(top.done == 1)
        #expect(top.planned == 55)
        // One of the 13 sessions dated up to Thursday Aug 20.
        #expect(top.stats.first == SummaryStat([.number("8"), .unit("%")], label: "Adherence"))
        #expect(top.blocks.flatMap(\.bars).first?.fill == .logged(share: 0.2))
    }

    /// A run ended on or after its last day ran in full: no "· Ended".
    @Test func aRunEndedAfterItsLastDayReadsAsFinished() throws {
        try fixture.store.endRun(on: fixture.today.day)

        #expect(try summary(on: home()).top.dates == "Aug 3 – Oct 18")
    }

    // MARK: - Main lifts

    /// Only the main lifts trained in the run, from the heaviest set of the first workout that trained each to the
    /// heaviest of the last, sorted by change: up in moss, down "−5", none "Same".
    @Test func mainLiftsGoFromTheFirstWorkoutToTheLastSortedByChange() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(245, 5), 2: lift(250, 3)]])
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(35, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(300, 5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(30, 5)]])
        try done(week: 3, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(165, 8)]])

        let lifts = try summary(on: home()).mainLifts

        #expect(
            lifts == [
                LiftChange(name: "Back Squat", start: "250", end: "300", change: .gain("+50")),
                LiftChange(name: "Weighted Pull-up", start: "35", end: "30", change: .loss("−5")),
            ])
    }

    @Test func aLiftThatDidNotMoveIsTheSame() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(242.5, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(242.5, 5)]])

        #expect(
            try summary(on: home()).mainLifts == [
                LiftChange(name: "Back Squat", start: "242.5", end: "242.5", change: .same)
            ])
    }

    // MARK: - Adherence

    /// Sets logged of planned, Avg RPE and its first block → last, training time and its average, the sessions
    /// missed up to the last day, and the weekday missed most.
    @Test func adherenceSumsTheRunsWorkouts() throws {
        let squat = try every("back-squat", week: 1, session: "lower-strength-squat", lift(245, 5))
        let pull = try every("weighted-pull-up", week: 7, session: "upper-strength-heavy-pull", lift(35, 5))
        try done(
            week: 1,
            session: "lower-strength-squat",
            sets: ["back-squat": squat],
            ratings: ["back-squat": 7],
            minutes: 50
        )
        try done(
            week: 7,
            session: "upper-strength-heavy-pull",
            sets: ["weighted-pull-up": pull],
            ratings: ["weighted-pull-up": 9],
            minutes: 70
        )

        let lines = try summary(on: home()).adherence
        let planned =
            try plannedSets(week: 1, session: "lower-strength-squat")
            + plannedSets(week: 7, session: "upper-strength-heavy-pull")

        // 55 sessions, 2 done: Tuesday, Friday and Saturday are each missed 11 times; Tuesday's first miss is first.
        #expect(
            lines == [
                ProgramSummary.Line(
                    label: "Sets", strong: "\(squat.count + pull.count)", rest: " of \(planned) as prescribed"),
                ProgramSummary.Line(label: "Avg RPE", strong: "8.0", rest: " · 7.0 → 9.0 across blocks"),
                ProgramSummary.Line(label: "Training time", strong: "2 h 0 m", rest: " · avg 1 h 0 m"),
                ProgramSummary.Line(label: "Missed", strong: "53", rest: " sessions"),
                ProgramSummary.Line(label: "Most missed", strong: nil, rest: "Tuesday · 11 of the 53"),
            ])
    }

    /// With nothing rated there is no average; with one block rated, no "across blocks".
    @Test func adherenceSaysOnlyWhatItHas() throws {
        try doAll(ofWeek: 1)
        let unrated = try summary(on: home()).adherence
        #expect(unrated[1] == ProgramSummary.Line(label: "Avg RPE", strong: "—", rest: ""))

        let squat = try every("back-squat", week: 2, session: "lower-strength-squat", lift(245, 5))
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": squat], ratings: ["back-squat": 8])
        #expect(try summary(on: home()).adherence[1] == ProgramSummary.Line(label: "Avg RPE", strong: "8.0", rest: ""))
    }

    @Test func withNothingMissedThereIsNoMostMissed() throws {
        for week in 1...11 { try doAll(ofWeek: week) }

        let lines = try summary(on: home()).adherence

        #expect(lines.last == ProgramSummary.Line(label: "Missed", strong: "0", rest: " sessions"))
    }

    /// The report is of its own run: an earlier run's workouts, of the same program, count for nothing in it.
    @Test func onlyTheRunsOwnWorkoutsAreCounted() throws {
        fixture.today.iso = "2026-08-20"
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(245, 5)]])
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-24")))
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(300, 5)]])
        fixture.today.iso = "2026-08-26"
        try fixture.store.endRun(on: fixture.today.day)

        let summary = try summary(on: home())

        #expect(summary.top.dates == "Aug 24 – Aug 26 · Ended")
        #expect(summary.top.done == 1)
        #expect(summary.adherence.first?.strong == "1")
        #expect(
            summary.mainLifts == [LiftChange(name: "Back Squat", start: "300", end: "300", change: .same)])
    }

    /// Ended while paused: no last planned day, so it ended early, and what the pause left undated is neither done
    /// nor missed. Paused Wednesday Aug 12 with nothing done: the seven sessions dated before it are missed.
    @Test func aRunEndedWhilePausedIsCountedToItsEnd() throws {
        try fixture.store.pauseRun(on: try #require(Day(iso: "2026-08-12")))
        fixture.today.iso = "2026-08-20"
        try fixture.store.endRun(on: fixture.today.day)

        let summary = try summary(on: home())

        #expect(summary.top.dates == "Aug 3 – Aug 20 · Ended")
        #expect(summary.top.planned == 55)
        #expect(
            summary.adherence.dropFirst(3).first == ProgramSummary.Line(label: "Missed", strong: "7", rest: " sessions")
        )
    }

    // MARK: - Reads and ways in

    /// The report needs the run's workouts: a read that fails is a failure, never an empty report.
    @Test func aHistoryReadThatFailsIsAFailure() throws {
        try doAll(ofWeek: 1)
        let storage = FailingStorage(fixture.store)
        let home = home(storage)
        storage.failsHistoryRead = true

        home.openSummary()

        guard case .summary(let model) = home.path.last, case .failed = model.page else {
            Issue.record("A failed read showed a report: \(home.path)")
            return
        }
    }

    /// The program-complete card opens its summary, titled the program's name.
    @Test func homesProgramCompleteCardOpensTheSummary() throws {
        let home = home()

        home.openSummary()

        guard case .summary(let model) = home.path.last else {
            Issue.record("No summary on the path: \(home.path)")
            return
        }
        #expect(model.title == "Pillars")
    }

    /// Mid-program there is no way in (NEEDS BEN 1): nothing is pushed.
    @Test func midProgramNothingOpens() throws {
        fixture.today.iso = "2026-08-20"
        let home = home()

        home.openSummary()

        #expect(home.path.isEmpty)
    }

    /// End program lands on the ended run's summary in the overview's place: Back goes to Home.
    @Test func endingFromTheOverviewOpensTheSummaryInItsPlace() throws {
        fixture.today.iso = "2026-08-20"
        let home = home()
        home.openOverview()
        guard case .overview(let overview) = home.path.last else {
            Issue.record("No overview: \(home.path)")
            return
        }
        overview.browsePrograms()

        overview.askToEnd()
        overview.confirmEnd()

        #expect(home.path.count == 1)
        guard case .summary(let model) = home.path.first, case .loaded(let page) = model.page else {
            Issue.record("End did not land on the summary: \(home.path)")
            return
        }
        #expect(page.top.dates == "Aug 3 – Aug 20 · Ended")
    }

    // MARK: - Helpers

    private func lift(_ pounds: Double, _ reps: Int) -> SetValues {
        SetValues(pounds: pounds, reps: reps)
    }

    /// Every set of `id` that week `week`'s `session` plans, each at `values`.
    private func every(_ id: String, week: Int, session: String, _ values: SetValues) throws -> [Int: SetValues] {
        let program = try Program.sample("pillars")
        let planned = try #require(program.sessions.first { $0.id == session })
        let sets = try #require(
            program.planned(planned, inWeek: week).flatMap(\.members).first { $0.exercise.id == id }?.sets)
        return Dictionary(uniqueKeysWithValues: (1...sets).map { ($0, values) })
    }

    /// Every set week `week`'s `session` plans.
    private func plannedSets(week: Int, session id: String) throws -> Int {
        let program = try Program.sample("pillars")
        let session = try #require(program.sessions.first { $0.id == id })
        return program.planned(session, inWeek: week).flatMap(\.members).map(\.sets).reduce(0, +)
    }

    /// Every session of week `week` done.
    private func doAll(ofWeek week: Int) throws {
        for session in try Program.sample("pillars").sessionsInOrder {
            try done(week: week, session: session.id)
        }
    }

    /// Starts and finishes session `session` of week `week`, with `sets` logged and `ratings` given, `minutes`
    /// long, an hour on from the last each time so the history keeps their order.
    private func done(
        week: Int,
        session: String,
        sets: [String: [Int: SetValues]] = [:],
        ratings: [String: Int] = [:],
        minutes: Int = 54
    ) throws {
        let start = fixture.clock.now
        try fixture.store.startWorkout(week: week, sessionID: session, at: start, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try fixture.store.logSet(exerciseID: id, number: number, values: set, at: start, in: .gmt)
            }
        }
        for (id, rpe) in ratings {
            try fixture.store.rate(exerciseID: id, rpe: rpe)
        }
        try fixture.store.finishWorkout(at: start.addingTimeInterval(Double(minutes) * 60))
        fixture.clock.now = start.addingTimeInterval(Double(max(minutes, 60)) * 60)
    }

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

    private func summary(on home: HomeModel) throws -> ProgramSummary {
        home.openSummary()
        guard case .summary(let model) = home.path.last, case .loaded(let page) = model.page else {
            throw NoSummary(path: "\(home.path)")
        }
        return page
    }

    private struct NoSummary: Error {
        let path: String
    }
}
