import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's Program card with sessions done (home-decisions turns 24 and 26, Locked: 24a, "one column per week,
/// bottom-up fill, moss done / blue current", and its stat row, Adherence · PRs · Sessions). Ben, 2026-12-02: "a
/// full bar is you completed all the workouts ... the blue part of that one should almost never be full because
/// again it relates to how many sessions you completed during the week." The run is the sample Pillars from Monday
/// 2026-08-03, training Monday, Tuesday, Thursday, Friday and Saturday; eleven weeks, a deload closing weeks 5
/// and 9. Today is Thursday 2026-08-20, in week 3, unless a test says otherwise.
struct HomeProgramFillTests {
    private let store: Store
    private let pillars: Program

    init() throws {
        store = try Store(.inMemory)
        pillars = try #require(Program.samples.first { $0.id == "pillars" })
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
    }

    /// Nothing done: every column is its empty track, the week under way in the accent and the rest in moss.
    @Test func withNoSessionDoneEveryColumnIsEmpty() throws {
        let fills = try home(on: "2026-08-20").card.blocks.flatMap(\.bars).map(\.fill)

        #expect(fills == (1...11).map { .logged(share: 0, ink: $0 == 3 ? .underway : .earned) })
    }

    /// A week behind is full only with all five done: week 1 four of five, week 2 all five. The week under way
    /// fills by what is done so far, two of five, in the accent; a week ahead is empty.
    @Test func eachColumnFillsByTheSessionsDoneOfThoseItPlans() throws {
        for (session, day) in zip(0..<4, ["2026-08-03", "2026-08-04", "2026-08-06", "2026-08-07"]) {
            try workout(session: session, week: 1, on: day)
        }
        for (session, day) in zip(0..<5, ["2026-08-10", "2026-08-11", "2026-08-13", "2026-08-14", "2026-08-15"]) {
            try workout(session: session, week: 2, on: day)
        }
        try workout(session: 0, week: 3, on: "2026-08-17")
        try workout(session: 1, week: 3, on: "2026-08-18")

        let fills = try home(on: "2026-08-20").card.blocks.flatMap(\.bars).map(\.fill)

        #expect(fills[0] == .logged(share: 0.8, ink: .earned))
        #expect(fills[1] == .logged(share: 1, ink: .earned))
        #expect(fills[2] == .logged(share: 0.4, ink: .underway))
        #expect(fills[3...].allSatisfy { $0 == .logged(share: 0, ink: .earned) })
    }

    /// A paused run's week keeps what was done in it, in the paused grey, not the accent.
    @Test func aPausedRunsWeekIsGreyAndKeepsWhatWasDone() throws {
        try workout(session: 1, week: 3, on: "2026-08-18")
        try store.pauseRun(on: try day("2026-08-20"))

        let fills = try home(on: "2026-08-27").card.blocks.flatMap(\.bars).map(\.fill)

        #expect(fills[2] == .logged(share: 0.2, ink: .paused))
    }

    /// A deload week is the half-height column, filled by its own sessions as any other: week 5 opens on Monday
    /// 2026-08-31, its first session that day.
    @Test func aDeloadWeekFillsByItsOwnSessions() throws {
        try workout(session: 0, week: 5, on: "2026-08-31")

        let bar = try #require(try home(on: "2026-09-02").card.blocks.flatMap(\.bars).first { $0.week == 5 })

        #expect(bar.isDeload)
        #expect(bar.fill == .logged(share: 0.2, ink: .underway))
    }

    /// Past its last week no week is under way: every column is moss, none blue.
    @Test func aFinishedRunsColumnsAreAllMoss() throws {
        try workout(session: 0, week: 11, on: "2026-10-12")

        let fills = try home(on: "2026-11-02").card.blocks.flatMap(\.bars).map(\.fill)

        #expect(fills.dropLast() == ArraySlice((1...10).map { _ in WeekBar.Fill.logged(share: 0, ink: .earned) }))
        #expect(fills.last == .logged(share: 0.2, ink: .earned))
    }

    /// The stat row under the columns: of the sessions due before today, those done; the PRs History judged in
    /// the run; the sessions done.
    @Test func theStatRowSaysAdherencePRsAndSessions() throws {
        for (session, day) in zip(0..<4, ["2026-08-03", "2026-08-04", "2026-08-06", "2026-08-07"]) {
            try workout(session: session, week: 1, on: day)
        }

        let stats = try home(on: "2026-08-20").stats

        // Due before Thursday the 20th: weeks 1 and 2, and Monday and Tuesday of week 3: twelve. Four done.
        #expect(stats.map(\.label) == ["Adherence", "PRs", "Sessions"])
        #expect(stats[0].value == "33%")
        #expect(stats[2].value == "4")
    }

    /// The run's first day, nothing due yet: no adherence to say.
    @Test func withNothingDueAdherenceIsADash() throws {
        let stats = try home(on: "2026-08-03").stats

        #expect(stats.map(\.value) == ["—", "0", "0"])
    }

    /// The ended run's card follows the same rule: a column is full only with every session of its week done,
    /// whether or not the end came first. Ended Thursday 2026-08-20 with Monday and Tuesday of week 3 done: two
    /// of five.
    @Test func theEndedRunsColumnsFillByTheSessionsDoneOfThoseItPlans() throws {
        try workout(session: 0, week: 3, on: "2026-08-17")
        try workout(session: 1, week: 3, on: "2026-08-18")
        try store.endRun(on: try day("2026-08-20"))

        let today = try day("2026-08-22")
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        guard case .loaded(.ended(let ended)) = model.program else {
            Issue.record("Home does not show the ended program")
            return
        }

        let fills = ended.card.blocks.flatMap(\.bars).map(\.fill)
        #expect(fills[2] == .logged(share: 0.4, ink: .earned))
        #expect(ended.stats.map(\.label) == ["Adherence", "PRs", "Sessions"])
        #expect(ended.stats[2].value == "2")
    }

    /// Does Pillars' session at place `session` (from 0) of week `week` on `iso`, at noon UTC.
    private func workout(session: Int, week: Int, on iso: String) throws {
        let moment = try #require(ISO8601DateFormatter().date(from: "\(iso)T12:00:00Z"))
        try store.startWorkout(week: week, sessionID: pillars.sessionsInOrder[session].id, at: moment, in: .gmt)
        try store.finishWorkout(at: moment.addingTimeInterval(3_600))
    }

    private func home(on iso: String) throws -> HomeRun {
        let today = try day(iso)
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            throw NoProgram()
        }
        return home
    }

    private struct NoProgram: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
