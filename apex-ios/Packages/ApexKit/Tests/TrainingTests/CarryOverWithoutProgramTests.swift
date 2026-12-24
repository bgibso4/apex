import Core
import Foundation
import Testing

@testable import Training

/// A run of an old program this build does not have comes over as workouts without a program (Ben, 2026-12-09,
/// issue 234: "Functional Athlete v2" brought over, not left out). Made-up rows, never his data.
struct CarryOverWithoutProgramTests {
    private typealias Rows = CarryOverTests

    /// An old run of a program APEX lacks, with `count` finished sessions on consecutive days from Mar 9.
    private static func v2(sessions count: Int = 1) -> OldRecords {
        OldRecords(
            programs: [
                Rows.run("v2", bundled: nil, status: "completed", on: "2026-03-09", name: "Functional Athlete v2")
            ],
            sessions: (1...count).map { day in
                let date = String(format: "2026-03-%02d", 8 + day)
                return Rows.session(
                    "v2-\(day)",
                    program: "v2",
                    week: 1,
                    day: "saturday",
                    date: date,
                    started: "\(date)T15:00:00.000Z",
                    completed: "\(date)T16:10:00.000Z")
            })
    }

    @Test func aSessionOfAProgramNotHereComesOverAsAWorkoutWithoutAProgram() throws {
        var old = Self.v2()
        old.sessions[0].notes = "Felt quick"
        old.sets = [
            Rows.set(1, session: "v2-1", loggedAt: "2026-03-09T15:10:00.000Z"),
            Rows.set(2, session: "v2-1", status: "completed_below", loggedAt: "2026-03-09T15:15:00.000Z"),
            Rows.set(3, session: "v2-1", status: "skipped", loggedAt: nil),
            Rows.set(1, session: "v2-1", exercise: "lat_pulldown", rpe: nil, loggedAt: "2026-03-09T15:30:00.000Z"),
        ]
        old.exerciseNotes = [OldRecords.ExerciseNote(sessionID: "v2-1", exerciseID: "back_squat", text: "Belt")]
        old.adjustments = [Rows.adjustment(230, "easy", at: "2026-03-09 16:09:00", session: "v2-1")]

        let carried = CarryOver(old, zone: Rows.zone)

        #expect(carried.runs.isEmpty)
        let workout = try #require(carried.withoutProgram.first)
        #expect(carried.withoutProgram.count == 1)
        #expect(workout.place == nil)
        #expect(try workout.startedAt == Rows.moment("2026-03-09T15:00:00.000Z"))
        #expect(try workout.finishedAt == Rows.moment("2026-03-09T16:10:00.000Z"))
        #expect(workout.zone == Rows.zone)
        #expect(workout.sets.map(\.exerciseID).sorted() == ["back-squat", "back-squat", "lat-pulldown"])
        #expect(workout.ratings == ["back-squat": 8])
        #expect(workout.notes == WorkoutNotes([nil: "Felt quick", "back-squat": "Belt"]))
        #expect(
            workout.answers == [
                "back-squat": ProgressionAnswer(Progression(direction: .stepUp, pounds: 230), taken: true)
            ])
        // Nothing is planned, so every exercise is an add, in the order first done, as the live workout keeps it.
        #expect(workout.changes.map(\.exerciseID) == ["back-squat", "lat-pulldown"])
        #expect(workout.changes.allSatisfy { $0.replaces == nil && $0.plan != nil })
        #expect(carried.report.leftOut == [.notDone: 1])
        #expect(carried.report.withoutProgram == ["Functional Athlete v2": 1])
        #expect(carried.report.written.workouts == 1)
        #expect(carried.report.written.sets == 3)
        #expect(carried.report.written.runs == 0)
        // An add is a mid-workout add only in a program's workout.
        #expect(carried.report.written.addedToWorkouts == 0)
    }

    /// Ben's six: every one comes over, oldest first, and none is weighed as done twice (no session, no week).
    @Test func everySessionComesOverOldestFirst() throws {
        var old = Self.v2(sessions: 6)
        old.sessions.reverse()

        let carried = CarryOver(old, zone: Rows.zone)

        #expect(carried.withoutProgram.map(\.day.iso) == (9...14).map { "2026-03-\($0 < 10 ? "0" : "")\($0)" })
        #expect(carried.report.withoutProgram == ["Functional Athlete v2": 6])
        #expect(carried.report.leftOut.isEmpty)
    }

    /// There is no session to list a protocol: every tick is left out, an unticked one as not done.
    @Test func itsProtocolsAreLeftOutAndCounted() {
        var old = Self.v2()
        old.protocols = [
            OldRecords.ProtocolRow(sessionID: "v2-1", type: "warmup", name: "Jump Rope", completed: true),
            OldRecords.ProtocolRow(sessionID: "v2-1", type: "conditioning", name: "Row", completed: false),
        ]

        let carried = CarryOver(old, zone: Rows.zone)

        #expect(carried.withoutProgram.first?.ticked == [])
        #expect(carried.report.leftOut == [.protocolNotInSession: 1, .notDone: 1])
    }

    /// The session rules hold as for a program's workout: no start, or never finished with nothing done, is left
    /// out; longer than two hours ends at two hours; its old day is weighed against the zone.
    @Test func theSessionRulesHold() {
        var old = Self.v2(sessions: 4)
        old.sessions[1].startedAt = nil
        old.sessions[2].completedAt = nil
        old.sessions[3].completedAt = "2026-03-14T15:00:00.000Z"
        old.sessions[3].date = "2026-03-13"

        let carried = CarryOver(old, zone: Rows.zone)

        #expect(carried.withoutProgram.count == 2)
        #expect(carried.withoutProgram.last?.minutes == 120)
        #expect(carried.report.leftOut == [.noStart: 1, .neverDone: 1])
        #expect(carried.report.capped == 1)
        #expect(carried.report.daysThatDisagree == 1)
        #expect(carried.report.withoutProgram == ["Functional Athlete v2": 2])
    }

    /// An exercise APEX does not have, logged only in such a workout, goes to the library as any other.
    @Test func anExerciseAPEXLacksIsAddedToTheLibrary() throws {
        var old = Self.v2()
        old.sets = [Rows.set(1, session: "v2-1", exercise: "zottman_curls", rpe: nil)]

        let carried = CarryOver(old, zone: Rows.zone, newID: { "made" })

        #expect(carried.added.map(\.id) == ["made"])
        #expect(carried.withoutProgram.first?.sets.map(\.exerciseID) == ["made"])
    }

    /// A program APEX lacks that brought nothing over is still named, so Ben knows which it was; one never started
    /// stays left out as before.
    @Test func aProgramNotHereThatBroughtNothingIsStillNamed() throws {
        let old = OldRecords(programs: [
            Rows.run("empty", bundled: nil, status: "completed", on: "2026-02-02", name: "Old Empty"),
            Rows.run("fa", bundled: nil, status: "inactive", on: nil, name: "Functional Athlete"),
        ])

        let report = CarryOver(old, zone: Rows.zone).report

        #expect(
            try report.leftOut == [
                .programNotHere(
                    CarryOverReport.LeftOutRun(
                        name: "Old Empty",
                        firstDay: #require(Day(iso: "2026-02-02")),
                        lastDay: #require(Day(iso: "2026-02-02")),
                        sessions: 0)): 1,
                .neverStarted(name: "Functional Athlete"): 1,
            ])
        #expect(report.withoutProgram.isEmpty)
    }

    /// A run that brought nothing over is named once: its sessions are what it held, not also each by its reason
    /// (review of PR 432).
    @Test func aRunThatBroughtNothingCountsItsSessionsOnce() throws {
        var old = Self.v2(sessions: 2)
        old.sessions[0].startedAt = nil
        old.sessions[1].startedAt = nil
        old.sets = [Rows.set(1, session: "v2-1")]

        let report = CarryOver(old, zone: Rows.zone).report

        #expect(
            try report.leftOut == [
                .programNotHere(
                    CarryOverReport.LeftOutRun(
                        name: "Functional Athlete v2",
                        firstDay: #require(Day(iso: "2026-03-09")),
                        lastDay: #require(Day(iso: "2026-03-10")),
                        sessions: 2)): 1,
                .withWhatHeldIt: 3,
            ])
        #expect(report.written.exercises == 0)
    }

    /// Its est. 1RMs count as any run's: the latest started run's wins, whichever program it was of.
    @Test func itsEstOneRepMaxesCountByTheDayItStarted() {
        var old = Self.v2()
        old.programs[0].oneRepMaxes = #"{"back_squat": 315}"#
        old.programs.append(
            Rows.run("p1", status: "archived", on: "2026-01-04", maxes: #"{"back_squat": 295, "bench_press": 220}"#))

        let carried = CarryOver(old, zone: Rows.zone)

        #expect(carried.estimatedMaxes == ["back-squat": 315, "bench-press": 220])
        #expect(carried.report.leftOut.isEmpty)
    }
}
