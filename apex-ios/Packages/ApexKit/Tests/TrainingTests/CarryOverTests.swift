import Core
import Foundation
import Testing

@testable import Training

/// Bringing the old records over (segment 11): how the old app's rows are fitted to this app's records, and every
/// row left out with why (`docs/plans/2026-12-02-old-records.md`).
struct CarryOverTests {
    static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt

    static func moment(_ text: String) throws -> Date {
        try Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }

    static func run(
        _ id: String = "p1",
        bundled: String? = "functional-athlete-pillars",
        status: String = "active",
        on day: String? = "2026-08-02",
        completed: String? = nil,
        maxes: String? = nil,
        name: String = "Functional Athlete — Pillars"
    ) -> OldRecords.Program {
        OldRecords.Program(
            id: id,
            bundledID: bundled,
            name: name,
            status: status,
            activatedOn: day,
            completedOn: completed,
            oneRepMaxes: maxes)
    }

    static func session(
        _ id: String = "s1",
        program: String = "p1",
        week: Int = 2,
        day: String = "sunday",
        date: String = "2026-08-09",
        started: String? = "2026-08-09T22:30:00.000Z",
        completed: String? = "2026-08-09T23:40:00.000Z"
    ) -> OldRecords.Session {
        OldRecords.Session(
            id: id,
            programID: program,
            week: week,
            dayTemplateID: day,
            date: date,
            startedAt: started,
            completedAt: completed)
    }

    static func set(
        _ number: Int,
        session: String = "s1",
        exercise: String = "back_squat",
        status: String = "completed",
        rpe: Double? = 8,
        loggedAt: String? = "2026-08-09T22:40:00.000Z"
    ) -> OldRecords.SetLog {
        OldRecords.SetLog(
            sessionID: session,
            exerciseID: exercise,
            number: number,
            pounds: 225,
            reps: 5,
            rpe: rpe,
            status: status,
            loggedAt: loggedAt)
    }

    /// One run with one finished session holding a row of every kind.
    private static func oneOfEveryRow() -> OldRecords {
        OldRecords(
            programs: [Self.run()],
            sessions: [
                {
                    var session = Self.session()
                    session.notes = "Felt strong"
                    return session
                }()
            ],
            sets: [Self.set(1), Self.set(2, status: "completed_below", loggedAt: "2026-08-09T22:45:00.000Z")],
            protocols: [OldRecords.ProtocolRow(sessionID: "s1", type: "warmup", name: "Jump Rope", completed: true)],
            exerciseNotes: [OldRecords.ExerciseNote(sessionID: "s1", exerciseID: "back_squat", text: "Belt")],
            adjustments: [
                OldRecords.Adjustment(
                    sessionID: "s1",
                    exerciseID: "back_squat",
                    newPounds: 230,
                    reason: "easy",
                    createdAt: "2026-08-09 23:39:00")
            ])
    }

    @Test func aRunAndItsFinishedSessionComeOverAsTheyWere() throws {
        let carried = CarryOver(Self.oneOfEveryRow(), zone: Self.zone)

        let run = try #require(carried.runs.first)
        #expect(run.programID == "pillars")
        #expect(run.startedOn.iso == "2026-08-02")
        #expect(run.endedOn == nil)
        let workout = try #require(run.workouts.first)
        #expect(workout.place?.week == 2)
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        #expect(workout.place?.sessionID == pillars.sessions(on: .sunday)[0].id)
        #expect(try workout.startedAt == Self.moment("2026-08-09T22:30:00.000Z"))
        #expect(try workout.finishedAt == Self.moment("2026-08-09T23:40:00.000Z"))
        #expect(workout.zone == Self.zone)
        #expect(
            try workout.sets == [
                LoggedSet(
                    exerciseID: "back-squat",
                    number: 1,
                    values: SetValues(pounds: 225, reps: 5),
                    loggedAt: Self.moment("2026-08-09T22:40:00.000Z")),
                LoggedSet(
                    exerciseID: "back-squat",
                    number: 2,
                    values: SetValues(pounds: 225, reps: 5),
                    loggedAt: Self.moment("2026-08-09T22:45:00.000Z")),
            ])
        #expect(workout.ratings == ["back-squat": 8])
        #expect(workout.ticked == [ProtocolTick(.warmUp, "Jump Rope")])
        #expect(workout.notes == WorkoutNotes([nil: "Felt strong", "back-squat": "Belt"]))
        #expect(
            workout.answers == [
                "back-squat": ProgressionAnswer(Progression(direction: .stepUp, pounds: 230), taken: true)
            ])
        #expect(carried.report.leftOut.isEmpty)
        #expect(carried.report.daysThatDisagree == 0)
        #expect(
            carried.report.written
                == CarryOver.Counts(
                    runs: 1, workouts: 1, sets: 2, ratings: 1, protocols: 1, notes: 2, answers: 1, estimatedMaxes: 0))
    }

    /// The run of "Functional Athlete v2" `everyRowThatHasNoPlaceHereIsLeftOutAndCounted` leaves out.
    private static func v2Run() throws -> CarryOverReport.LeftOutRun {
        CarryOverReport.LeftOutRun(
            name: "Functional Athlete v2",
            firstDay: try #require(Day(iso: "2026-08-02")),
            lastDay: try #require(Day(iso: "2026-08-09")),
            sessions: 1)
    }

    @Test func everyRowThatHasNoPlaceHereIsLeftOutAndCounted() throws {
        let old = OldRecords(
            programs: [
                Self.run(),
                Self.run("never", on: nil),
                Self.run("v2", bundled: nil, status: "archived", name: "Functional Athlete v2"),
                OldRecords.Program(
                    id: "sample",
                    bundledID: "pillars-hypertrophy",
                    name: "",
                    status: "inactive",
                    activatedOn: "2026-01-01",
                    isSample: true),
            ],
            sessions: [
                Self.session(),
                Self.session("of-v2", program: "v2"),
                Self.session("saturday", day: "saturday"),
                Self.session("week-99", week: 99),
                Self.session("no-start", week: 3, started: nil),
                Self.session("never-done", week: 4, completed: nil),
            ],
            sets: [
                Self.set(1),
                Self.set(2, status: "pending", loggedAt: nil),
                Self.set(3, status: "skipped", loggedAt: nil),
                Self.set(1, exercise: "sled_push"),
                Self.set(1, exercise: "lying_leg_curl", rpe: 5),
                Self.set(1, session: "of-v2"),
                Self.set(1, session: "saturday"),
            ],
            protocols: [
                OldRecords.ProtocolRow(sessionID: "s1", type: "warmup", name: "Jump Rope", completed: false),
                OldRecords.ProtocolRow(sessionID: "s1", type: "conditioning", name: "Row", completed: true),
            ],
            unhomed: ["run_logs": 3, "personal_records": 2])

        let report = CarryOver(old, zone: Self.zone).report

        #expect(
            report.leftOut == [
                .sample: 1, .neverStarted(name: "Functional Athlete — Pillars"): 1,
                .programNotHere(try Self.v2Run()): 1,
                .withWhatHeldIt: 3, .sessionNotInProgram: 2,
                .noStart: 1, .neverDone: 1, .notDone: 3, .ratingOutside: 1,
                .protocolNotInSession: 1, .noHome("run_logs"): 3, .workedOut: 2,
            ])
        #expect(report.written.workouts == 1)
        #expect(report.written.sets == 3)
        #expect(report.written.exercises == 1)
    }

    @Test func aSessionNeverFinishedWithSetsLoggedEndsAtItsLastSet() throws {
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [Self.session(completed: nil)],
            sets: [
                Self.set(1, loggedAt: "2026-08-09T22:50:00.000Z"), Self.set(2, loggedAt: "2026-08-09T22:58:00.000Z"),
            ])

        let workout = try #require(CarryOver(old, zone: Self.zone).runs.first?.workouts.first)

        #expect(try workout.finishedAt == Self.moment("2026-08-09T22:58:00.000Z"))
    }

    @Test func aSessionDoneTwiceInAWeekKeepsTheOneWithMoreLogged() throws {
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [Self.session("thin"), Self.session("full", started: "2026-08-09T23:00:00.000Z")],
            sets: [Self.set(1, session: "thin"), Self.set(1, session: "full"), Self.set(2, session: "full")])

        let carried = CarryOver(old, zone: Self.zone)

        #expect(try carried.runs.first?.workouts.map(\.startedAt) == [Self.moment("2026-08-09T23:00:00.000Z")])
        #expect(carried.report.leftOut == [.doneTwice: 1, .withWhatHeldIt: 1])
    }

    @Test func aRunEndsOnItsLastDayAndNeverBeforeItsFirst() {
        let old = OldRecords(
            programs: [
                Self.run("early", status: "archived", on: "2026-03-01", completed: "2026-02-01"),
                Self.run("no-day", status: "completed", on: "2026-05-03"),
                Self.run("p1"),
            ],
            sessions: [
                Self.session(
                    program: "no-day",
                    date: "2026-05-10",
                    started: "2026-05-10T22:30:00.000Z",
                    completed: "2026-05-10T23:30:00.000Z")
            ],
            sets: [Self.set(1, loggedAt: "2026-05-10T22:40:00.000Z")])

        let runs = CarryOver(old, zone: Self.zone).runs

        #expect(runs.map(\.endedOn?.iso) == ["2026-03-01", "2026-05-10", nil])
    }

    @Test func eachMainLiftTakesTheEstOneRepMaxOfTheLatestRunThatHasOne() {
        let old = OldRecords(programs: [
            Self.run("a", status: "archived", on: "2026-01-04", maxes: #"{"back_squat": 300, "bench_press": 220}"#),
            Self.run("b", on: "2026-03-01", maxes: #"{"back_squat": 315, "lat_pulldown": 150, "sled_push": 90}"#),
        ])

        let carried = CarryOver(old, zone: Self.zone)

        #expect(carried.estimatedMaxes == ["back-squat": 315, "bench-press": 220])
        #expect(carried.report.leftOut == [.maxNotHere: 2])
    }

    @Test func aWorkoutWhoseOldDayIsNotItsDayInTheZoneIsCounted() {
        let old = OldRecords(
            programs: [Self.run()], sessions: [Self.session(date: "2026-08-10")], sets: [Self.set(1)])

        #expect(CarryOver(old, zone: Self.zone).report.daysThatDisagree == 1)
    }

    @Test func everyOldIDNamesSomethingThisBuildHas() {
        let exercises = Set(
            Program.builtIn.flatMap {
                $0.sessions.flatMap(\.exercises).map(\.exercise.id) + $0.mainLifts.map(\.lift.id)
            })
        #expect(Set(OldIDs.exercises.values).isSubset(of: exercises))
        let programs = Set(Program.builtIn.map(\.id))
        #expect(Set(OldIDs.programs.values).isSubset(of: programs))
        #expect(Set(OldIDs.programNames.values).isSubset(of: programs))
    }
}
