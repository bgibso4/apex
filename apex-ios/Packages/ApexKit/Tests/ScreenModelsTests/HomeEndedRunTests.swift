import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home with no program active, after one has ended (Ben, 2026-12-01: "if you've never done a program maybe you
/// wouldn't see that card, but if you have a historical program you should"): No Active Program naming what ended,
/// This week, and the ended program's card. The Home demo's `Ended` (design/export/app/home.dc.html, `psEnded`).
/// The run is the sample Pillars from Monday 2026-08-03, training Monday, Tuesday, Thursday, Friday and Saturday,
/// ended on Thursday 2026-08-20; today is Saturday 2026-08-22.
struct HomeEndedRunTests {
    private let store: Store
    private let pillars: Program

    init() throws {
        store = try Store(.inMemory)
        pillars = try #require(Program.samples.first { $0.id == "pillars" })
    }

    /// Never a program: the top card alone, naming nothing.
    @Test func withNoProgramEverHomeHasNothingButItsTopCard() throws {
        #expect(try home(on: "2026-08-22").program == .loaded(.none))
    }

    @Test func theEndedProgramIsNamedAboveNoActiveProgramAndOnItsCard() throws {
        let ended = try endedPillars()

        #expect(ended.eyebrow == "Pillars ended Aug 20")
        #expect(ended.card.name == "Pillars")
        #expect(ended.note == "Ended Aug 20")
    }

    /// This week keeps what was done (moss, a workout that date, the Friday session done on Wednesday too) and what
    /// was planned and not logged up to the last day; nothing after it is ringed; today has its ring.
    @Test func thisWeekKeepsThePastAndRingsNothingAfterTheLastDay() throws {
        try workout(session: 1, week: 3, on: "2026-08-18")
        try workout(session: 3, week: 3, on: "2026-08-19")

        let week = try endedPillars().week

        #expect(week.map(\.number) == ["16", "17", "18", "19", "20", "21", "22"])
        #expect(week.map(\.mark) == [.none, .notLogged, .done, .done, .notLogged, .none, .today])
    }

    /// A column per week, filled by the share of its sessions done of those it plans, whether or not the end came
    /// first (Ben, 2026-12-02: "a full bar is you completed all the workouts"). Week 1: four of five. Week 3: two of
    /// five, Friday's done on Wednesday. Every other week: none.
    @Test func eachColumnIsTheShareOfItsWeeksSessionsDoneUpToTheEnd() throws {
        for (session, day) in zip(0..<4, ["2026-08-03", "2026-08-04", "2026-08-06", "2026-08-07"]) {
            try workout(session: session, week: 1, on: day)
        }
        try workout(session: 1, week: 3, on: "2026-08-18")
        try workout(session: 3, week: 3, on: "2026-08-19")

        let fills = try endedPillars().card.blocks.flatMap(\.bars).map(\.fill)

        #expect(fills == [0.8, 0, 0.4, 0, 0, 0, 0, 0, 0, 0, 0].map { WeekBar.Fill.logged(share: $0, ink: .earned) })
    }

    /// The run that ended is of a program this build lacks: Home names nothing, as it did before (AGENTS.md,
    /// "Data": a failure there would take Home's "Choose a program" away for a line of context).
    @Test func aProgramThisBuildLacksLeavesNothingButTheTopCard() throws {
        try store.startRun(of: "retired", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        #expect(try home(on: "2026-08-22").program == .loaded(.none))
    }

    /// A workout without a program open under the ended run's card leaves its PRs counted, never "—".
    @Test func aWorkoutWithoutAProgramOpenKeepsTheEndedRunsPRs() throws {
        try workout(session: 0, week: 1, on: "2026-08-03")
        _ = try endedPillars()
        try store.startWorkoutWithoutProgram(at: .now, in: .gmt)

        guard case .loaded(.ended(let ended)) = try home(on: "2026-08-22").program else {
            Issue.record("Home does not show the ended program")
            return
        }
        #expect(ended.stats.first { $0.label == "PRs" }?.value == "0")
    }

    /// The ended run as Home shows it on 2026-08-22.
    private func endedPillars() throws -> HomeEndedRun {
        if try store.currentRun() == nil, try store.lastEndedRun() == nil {
            try store.startRun(of: "pillars", on: try day("2026-08-03"))
        }
        try store.endRun(on: try day("2026-08-20"))
        guard case .loaded(.ended(let ended)) = try home(on: "2026-08-22").program else {
            Issue.record("Home does not show the ended program")
            throw NotEnded()
        }
        return ended
    }

    /// Starts Pillars on its first day if no run is on, then does Pillars' session at place `session` (from 0) of
    /// week `week` on `iso`, at noon UTC.
    private func workout(session: Int, week: Int, on iso: String) throws {
        if try store.currentRun() == nil {
            try store.startRun(of: "pillars", on: try day("2026-08-03"))
        }
        let moment = try #require(ISO8601DateFormatter().date(from: "\(iso)T12:00:00Z"))
        try store.startWorkout(week: week, sessionID: pillars.sessions[session].id, at: moment, in: .gmt)
        try store.finishWorkout(at: moment.addingTimeInterval(3_600))
    }

    private func home(on iso: String) throws -> HomeModel {
        let today = try day(iso)
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
    }

    private struct NotEnded: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
