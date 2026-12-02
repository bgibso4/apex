import Core
import Testing
import Training

/// Issue 176: a pause moves what was still to come, never a session already done. The session left off is the first
/// not done (AGENTS.md, "A program's two screens"): done, then paused the same day, that session stays on its day.
/// The overview demo's week, from Monday 2026-08-03: week 3 is Monday 17 to Sunday 23, its sessions on 17, 18, 20,
/// 21 and 22.
struct DoneThenPausedTests {
    /// Thursday's session done, then the run paused that evening and resumed the Tuesday after: Friday's is the one
    /// left off, back the Friday after; Thursday's stays on Thursday 20.
    @Test func aSessionDoneOnTheDayOfThePauseStaysOnItsDay() throws {
        let run = try run(pauses: [("2026-08-20", "2026-08-25")], done: [try done(3, "thursday", on: "2026-08-20")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-20", "2026-08-28", "2026-08-29",
            ])
        #expect(run.firstDay(ofWeek: 4, of: Self.fiveDays)?.iso == "2026-08-31")
    }

    /// Resumed on the day of the session left off, Friday: nothing was missed, so nothing moves.
    @Test func resumedOnTheDayOfTheFirstNotDoneNothingMoves() throws {
        let untouched = try run()
        let run = try run(pauses: [("2026-08-20", "2026-08-21")], done: [try done(3, "thursday", on: "2026-08-20")])

        #expect(everyDay(of: run) == everyDay(of: untouched))
        #expect(run.lastDay(of: Self.fiveDays) == untouched.lastDay(of: Self.fiveDays))
    }

    /// A session done ahead of its day, before the pause, is not left off either.
    @Test func aSessionDoneAheadBeforeThePauseStaysOnItsDay() throws {
        let run = try run(pauses: [("2026-08-19", "2026-08-25")], done: [try done(3, "thursday", on: "2026-08-18")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-20", "2026-08-28", "2026-08-29",
            ])
    }

    /// Still paused: the session done keeps its day; what follows it has none, and the run picks up at Friday's.
    @Test func whilePausedTheSessionDoneKeepsItsDay() throws {
        let run = try run(pauses: [("2026-08-20", nil)], done: [try done(3, "thursday", on: "2026-08-20")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == ["2026-08-17", "2026-08-18", "2026-08-20", nil, nil])
        #expect(run.leftOff(of: Self.fiveDays)?.id == "friday")
    }

    /// Done on the run's last session, then paused: nothing is left to come back to, so nothing is undated.
    @Test func pausedAfterTheLastSessionIsDoneNothingIsUndated() throws {
        let last = try day("2026-10-17")
        let run = try run(pauses: [("2026-10-17", nil)], done: [try done(11, "saturday", on: "2026-10-17")])

        #expect(run.sessions(of: Self.fiveDays).allSatisfy { $0.day != nil })
        #expect(run.leftOff(of: Self.fiveDays) == nil)
        #expect(run.lastDay(of: Self.fiveDays) == last.adding(days: 1))
    }

    /// What counts is what was done by the day of the pause. Thursday's, left off and then done after he came back,
    /// is where the pause moved it: done later never moves the run back.
    @Test func aSessionDoneAfterThePauseIsWhereThePauseMovedIt() throws {
        let run = try run(pauses: [("2026-08-20", "2026-08-25")], done: [try done(3, "thursday", on: "2026-08-27")])

        #expect(
            days(run.sessions(inWeek: 3, of: Self.fiveDays)) == [
                "2026-08-17", "2026-08-18", "2026-08-27", "2026-08-28", "2026-08-29",
            ])
    }

    /// The overview demo's week: five sessions, Monday, Tuesday, Thursday, Friday and Saturday, each named for its
    /// day. Eleven weeks.
    private static let fiveDays = Program(
        id: "five-days",
        name: "Five days",
        goal: "Strength",
        level: "Intermediate",
        line: "Eleven weeks of five days.",
        blocks: [.init("Only", weeks: 11)],
        weekStart: .sunday,
        sessions: [
            .init("Monday", on: .monday), .init("Tuesday", on: .tuesday), .init("Thursday", on: .thursday),
            .init("Friday", on: .friday), .init("Saturday", on: .saturday),
        ]
    )

    private func run(pauses: [(String, String?)] = [], done: [DoneSession] = []) throws -> ProgramRun {
        ProgramRun(
            programID: Self.fiveDays.id,
            startedOn: try day("2026-08-03"),
            pauses: try pauses.map { ProgramPause(pausedOn: try day($0.0), resumedOn: try $0.1.map(day)) },
            done: done
        )
    }

    private func done(_ week: Int, _ sessionID: String, on iso: String) throws -> DoneSession {
        DoneSession(week: week, sessionID: sessionID, on: try day(iso))
    }

    private func days(_ sessions: [ScheduledSession]) -> [String?] {
        sessions.map { $0.day?.iso }
    }

    private func everyDay(of run: ProgramRun) -> [String?] {
        (1...Self.fiveDays.weekCount).flatMap { days(run.sessions(inWeek: $0, of: Self.fiveDays)) }
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
