import Core
import Foundation
import Testing

@testable import Training

/// What Ben's first real import showed (2026-12-02 night, issue 234; `docs/plans/2026-12-03-import-real-data.md`),
/// each on made-up rows shaped like the old schema: never his data.
struct CarryOverRealDataTests {
    private typealias Rows = CarryOverTests

    /// The import's side of the skipped day: a session planned on a Sunday and never logged is still that run's
    /// Sunday, so Calendar can say it was missed (Ben's April 19).
    @Test func aRunPlansTheSundayItsSessionWasSkippedOn() throws {
        let old = OldRecords(
            programs: [Rows.run(bundled: "functional-athlete", status: "completed", on: "2026-04-12")],
            sessions: [
                Rows.session(
                    week: 1,
                    date: "2026-04-12",
                    started: "2026-04-12T14:00:00.000Z",
                    completed: "2026-04-12T15:00:00.000Z")
            ])

        let run = try #require(CarryOver(old, zone: Rows.zone).runs.first)
        let program = try #require(Program.builtIn.first { $0.id == run.programID })
        let week2 = ProgramRun(programID: run.programID, startedOn: run.startedOn).sessions(inWeek: 2, of: program)

        let sunday = try #require(week2.first { $0.day == Day(iso: "2026-04-19") })
        #expect(sunday.session.name == "Athletic Power & Conditioning")
    }

    /// Ben, 2026-12-02 night: "any of these sessions should never have gone over two hours ... just cap at 2".
    @Test func aWorkoutLongerThanTwoHoursEndsTwoHoursAfterItsStart() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session(started: "2026-08-09T22:30:00.000Z", completed: "2026-08-12T22:30:00.000Z")],
            sets: [Rows.set(1, loggedAt: "2026-08-09T22:40:00.000Z")])

        let carried = CarryOver(old, zone: Rows.zone)
        let workout = try #require(carried.runs.first?.workouts.first)

        #expect(try workout.startedAt == Rows.moment("2026-08-09T22:30:00.000Z"))
        #expect(try workout.finishedAt == Rows.moment("2026-08-10T00:30:00.000Z"))
        #expect(try workout.sets.first?.loggedAt == Rows.moment("2026-08-09T22:40:00.000Z"))
        #expect(carried.report.capped == 1)
        #expect(carried.report.lines.contains("1 workout capped at two hours"))
    }

    @Test func aWorkoutOfTwoHoursOrLessKeepsItsEnd() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [
                Rows.session("s1", started: "2026-08-09T22:30:00.000Z", completed: "2026-08-10T00:30:00.000Z"),
                Rows.session(
                    "s2",
                    day: "monday",
                    date: "2026-08-10",
                    started: "2026-08-10T22:30:00.000Z",
                    completed: "2026-08-11T00:29:00.000Z"),
            ])

        let carried = CarryOver(old, zone: Rows.zone)
        let ends = try #require(carried.runs.first?.workouts).map(\.finishedAt)

        #expect(try ends == [Rows.moment("2026-08-10T00:30:00.000Z"), Rows.moment("2026-08-11T00:29:00.000Z")])
        #expect(carried.report.capped == 0)
        #expect(!carried.report.lines.contains { $0.contains("capped") })
    }
}
