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
    }

    /// The old library's row of an exercise this build does not have.
    private static func library(
        _ id: String,
        name: String,
        type: String = "accessory",
        muscles: String = "[]",
        increment: Double? = nil
    ) -> OldRecords.LibraryExercise {
        OldRecords.LibraryExercise(id: id, name: name, type: type, muscleGroups: muscles, weightIncrement: increment)
    }

    /// Ids the tests can predict, in the order the import asks for them.
    private static func ids() -> () -> Exercise.ID {
        var next = 0
        return {
            next += 1
            return "00000000-0000-0000-0000-00000000000\(next)"
        }
    }

    /// An exercise this build does not have comes over as an added one, made from the old library's row, and its
    /// sets, RPE, note and progression come with it (the real report: jump_lunges, lat_pulldowns_machine,
    /// leg_extension, 3 rows each).
    @Test func anExerciseThisBuildLacksComesOverAsAnAddedOne() throws {
        var old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1, exercise: "leg_extension"), Rows.set(2, exercise: "leg_extension")],
            exerciseNotes: [OldRecords.ExerciseNote(sessionID: "s1", exerciseID: "leg_extension", text: "Seat 4")],
            adjustments: [
                OldRecords.Adjustment(
                    sessionID: "s1",
                    exerciseID: "leg_extension",
                    newPounds: 230,
                    reason: "easy",
                    createdAt: "2026-08-09 23:39:00")
            ])
        old.exercises = [
            Self.library("leg_extension", name: "Leg Extension", muscles: #"["quads"]"#, increment: 5),
            Self.library("back_squat", name: "Back Squat", type: "main"),
        ]

        let carried = CarryOver(old, zone: Rows.zone, newID: Self.ids())
        let added = try #require(carried.added.first)
        let workout = try #require(carried.runs.first?.workouts.first)

        #expect(carried.added.count == 1)
        #expect(
            added.fields
                == ExerciseFields(name: "Leg Extension", muscles: [.quads], liftType: .accessory, progressionStep: 5))
        #expect(workout.sets.map(\.exerciseID) == [added.id, added.id])
        #expect(workout.ratings[added.id] == 8)
        #expect(workout.notes[added.id] == "Seat 4")
        #expect(workout.answers[added.id] != nil)
        #expect(carried.report.written.exercises == 1)
        #expect(!carried.report.leftOut.keys.contains { String(describing: $0).contains("leg_extension") })
    }

    /// With no row in the old library its name is made from its id, and it trains nothing it can name.
    @Test func anExerciseWithNoLibraryRowIsNamedFromItsID() throws {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1, exercise: "jump_lunges"), Rows.set(1, session: "s1", exercise: "lat_pulldowns_machine")])

        let added = CarryOver(old, zone: Rows.zone, newID: Self.ids()).added.map(\.fields)

        #expect(added.map(\.name) == ["Jump Lunges", "Lat Pulldowns Machine"])
        #expect(added.allSatisfy { $0.muscles.isEmpty && $0.liftType == .automatic && $0.progressionStep == 5 })
    }

    /// An old exercise whose name is a built-in's is that exercise, never a second of the same name.
    @Test func anExerciseNamedAsABuiltInIsTheBuiltIn() throws {
        var old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1, exercise: "squat_back_v1")])
        old.exercises = [Self.library("squat_back_v1", name: "back squat")]

        let carried = CarryOver(old, zone: Rows.zone, newID: Self.ids())

        #expect(carried.added.isEmpty)
        #expect(carried.runs.first?.workouts.first?.sets.map(\.exerciseID) == ["back-squat"])
    }

    /// The old app's words for muscles, to this app's (`OldIDs.muscles`): the ones with no muscle here go.
    @Test func oldMuscleWordsBecomeThisAppsMuscles() {
        let words = #"["Quads", "upper_back", "shoulders", "grip", "cardio"]"#
        #expect(OldIDs.muscles(words) == [.quads, .upperBack, .frontDelts, .sideDelts, .forearms])
        #expect(OldIDs.muscles("not json").isEmpty)
    }

    /// The old library's rows nothing logged are counted, with no exercise made.
    @Test func libraryRowsNothingLoggedAreCounted() {
        var old = OldRecords(programs: [Rows.run()], sessions: [Rows.session()], sets: [Rows.set(1)])
        old.exercises = [Self.library("leg_extension", name: "Leg Extension"), Self.library("curls", name: "Curls")]

        let carried = CarryOver(old, zone: Rows.zone, newID: Self.ids())

        #expect(carried.added.isEmpty)
        #expect(carried.report.leftOut[.libraryNotNeeded] == 2)
    }

    /// Ben, of the real report: "i dont know what run this was." A run of a program this build lacks is named, with
    /// its days and its sessions; so is a program never started.
    @Test func whatIsLeftOutIsNamed() throws {
        let held = (1...6).map { number in
            Rows.session("v2-\(number)", program: "v2", week: number, date: "2026-03-0\(number)")
        }
        let old = OldRecords(
            programs: [
                Rows.run(
                    "v2",
                    bundled: nil,
                    status: "completed",
                    on: "2026-03-02",
                    completed: "2026-04-10",
                    name: "Functional Athlete — v2"),
                Rows.run("hyp", bundled: nil, status: "inactive", on: nil, name: "Pillars — Hypertrophy"),
            ],
            sessions: held)

        let leftOut = CarryOver(old, zone: Rows.zone).report.leftOut

        #expect(
            try leftOut[
                .programNotHere(
                    CarryOverReport.LeftOutRun(
                        name: "Functional Athlete — v2",
                        firstDay: #require(Day(iso: "2026-03-02")),
                        lastDay: #require(Day(iso: "2026-04-10")),
                        sessions: 6))] == 1)
        #expect(leftOut[.neverStarted(name: "Pillars — Hypertrophy")] == 1)
    }

    /// A run with no day it ended reads its last session's; one with no sessions, its first day alone.
    @Test func aLeftOutRunWithNoEndReadsItsLastSession() throws {
        let old = OldRecords(
            programs: [
                Rows.run("a", bundled: nil, on: "2026-03-02", name: "Old A"),
                Rows.run("b", bundled: nil, on: "2025-12-29", name: "Old B"),
            ],
            sessions: [
                Rows.session("a1", program: "a", date: "2026-03-02"),
                Rows.session("a2", program: "a", date: "2026-03-20"),
            ])

        let runs = CarryOver(old, zone: Rows.zone).report.leftOut.keys.compactMap {
            if case .programNotHere(let run) = $0 { run } else { nil }
        }

        #expect(
            try Set(runs.map { "\($0.name) \($0.firstDay) \($0.lastDay) \($0.sessions)" })
                == [
                    "Old A \(#require(Day(iso: "2026-03-02"))) \(#require(Day(iso: "2026-03-20"))) 2",
                    "Old B \(#require(Day(iso: "2025-12-29"))) \(#require(Day(iso: "2025-12-29"))) 0",
                ])
    }

    /// An exercise named only by a workout left out (here a session never finished, nothing done) is not made.
    @Test func anExerciseOfAWorkoutLeftOutIsNotAdded() {
        let old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session(completed: nil)],
            sets: [Rows.set(1, exercise: "leg_extension", status: "skipped", loggedAt: nil)])

        let carried = CarryOver(old, zone: Rows.zone, newID: Self.ids())

        #expect(carried.added.isEmpty)
        #expect(carried.report.written.exercises == 0)
    }

    /// Two old exercises of one name, whatever its case, are one added exercise.
    @Test func twoOldExercisesOfOneNameAreOneAdded() throws {
        var old = OldRecords(
            programs: [Rows.run()],
            sessions: [Rows.session()],
            sets: [Rows.set(1, exercise: "leg_ext"), Rows.set(2, exercise: "leg_extension_v2")])
        old.exercises = [
            Self.library("leg_ext", name: "Leg Extension"), Self.library("leg_extension_v2", name: "leg extension"),
        ]

        let carried = CarryOver(old, zone: Rows.zone, newID: Self.ids())
        let added = try #require(carried.added.first)

        #expect(carried.added.count == 1)
        #expect(carried.runs.first?.workouts.first?.sets.map(\.exerciseID) == [added.id, added.id])
        #expect(carried.report.leftOut[.libraryNotNeeded] == nil)
    }
}
