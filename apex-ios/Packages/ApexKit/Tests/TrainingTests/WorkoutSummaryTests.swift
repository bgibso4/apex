import Foundation
import Testing
import Training

/// A finished workout's numbers, as Workout complete's earned card and its PRs say them and Session detail will
/// (APEX README, "Workout complete"; workout-notes: "Its numbers must match what Session detail then shows").
struct WorkoutSummaryTests {
    private static let squat = Exercise(id: "squat", name: "Squat", takesWeight: true)
    private static let row = Exercise(id: "row", name: "Row", takesWeight: true)
    private static let jump = Exercise(id: "jump", name: "Jump")

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.mainLift(squat)),
            .single(.accessory(row, [SetWork(sets: 3, .reps(8))])),
            .single(.work(jump, [SetWork(sets: 2, .reps(5))])),
        ])

    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [Program.Block("Base", weeks: 1, rpeCap: 8)],
        weekStart: .monday,
        sessions: [session],
        mainLifts: [MainLift(squat, weeks: [.sets(3, reps: 5, percent: 80)])],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func logged(_ id: String, _ number: Int, _ pounds: Double? = nil, _ reps: Int? = nil) -> LoggedSet {
        LoggedSet(
            exerciseID: id,
            number: number,
            values: SetValues(pounds: pounds, reps: reps),
            loggedAt: Self.start.addingTimeInterval(60)
        )
    }

    private func summary(
        _ sets: [LoggedSet] = [],
        ratings: [Exercise.ID: Int] = [:],
        after seconds: TimeInterval = 3600,
        histories: [Exercise.ID: LiftHistory] = [:],
        skipReasons: [Exercise.ID: SkipReason] = [:]
    ) -> WorkoutSummary? {
        let record = WorkoutRecord(
            week: 1,
            sessionID: "day",
            startedAt: Self.start,
            zone: .gmt,
            sets: sets,
            ratings: ratings,
            skipReasons: skipReasons
        )
        return WorkoutSummary(
            program: Self.program,
            session: Self.session,
            record: record.finished(at: Self.start.addingTimeInterval(seconds)),
            histories: histories)
    }

    @Test func aWorkoutInProgressHasNoSummary() {
        let record = WorkoutRecord(week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt)
        #expect(
            WorkoutSummary(program: Self.program, session: Self.session, record: record, histories: [:]) == nil)
    }

    @Test func finishingNeverEndsBeforeTheStart() {
        let record = WorkoutRecord(week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt)
        #expect(record.finished(at: Self.start.addingTimeInterval(-60)).finishedAt == Self.start)
        #expect(record.finished(at: Self.start.addingTimeInterval(60)).finishedAt == Self.start.addingTimeInterval(60))
    }

    /// The demo's `Math.max(1, Math.round(clock / 60))`.
    @Test func timeIsTheMinutesRoundedAndAtLeastOne() {
        #expect(summary(after: 83 * 60 + 29)?.minutes == 83)
        #expect(summary(after: 83 * 60 + 31)?.minutes == 84)
        #expect(summary(after: 10)?.minutes == 1)
    }

    /// The demo: Sets counts logged sets over planned sets. A set holding numbers but not ticked is not logged.
    @Test func setsAreLoggedOfPlanned() {
        let sets = [
            logged("squat", 1, 225, 5), logged("squat", 2, 225, 5), logged("row", 1, 160, 8),
            LoggedSet(exerciseID: "row", number: 2, values: SetValues(pounds: 160, reps: 8), loggedAt: nil),
        ]
        let summary = summary(sets)
        #expect(summary?.setsLogged == 3)
        // Squat 3, Row 3, Jump 2.
        #expect(summary?.setsPlanned == 8)
    }

    /// The demo: Avg RPE averages the exercises rated with every set logged (`rps`): one rated, then a set
    /// un-ticked, is not counted.
    @Test func averageRPEIsOfTheRatedFinishedExercises() {
        let sets =
            [logged("row", 1, 160, 8), logged("row", 2, 160, 8), logged("row", 3, 160, 8)]
            + [logged("jump", 1, nil, 5), logged("jump", 2, nil, 5)]
        #expect(summary(sets, ratings: ["row": 8, "jump": 7])?.averageRPE == 7.5)
        #expect(summary(Array(sets.dropLast()), ratings: ["row": 8, "jump": 7])?.averageRPE == 8)
        #expect(summary(sets)?.averageRPE == nil)
    }

    /// One row an exercise with a tag, in the session's order, with its kind (plan, rule 6).
    @Test func recordsAreTheTaggedExercisesInTheSessionsOrder() {
        let sets = [logged("row", 1, 165, 8), logged("squat", 1, 230, 5), logged("jump", 1, nil, 5)]
        let histories = [
            "row": LiftHistory(heaviest: [8: 160]),
            "squat": LiftHistory(heaviest: [1: 300, 5: 225]),
            "jump": LiftHistory(heaviest: [5: 0]),
        ]
        let records = summary(sets, histories: histories)?.records
        #expect(records?.map(\.exercise.id) == ["squat", "row"])
        #expect(records?.first?.kind == .reps(5, pounds: 230))
        #expect(records?.last?.kind == .estimatedMax(pounds: 165 * 38 / 30))
    }

    @Test func aFirstTimeHasNoRecords() {
        #expect(summary([logged("row", 1, 165, 8)])?.records == [])
    }

    /// APEX README, "Workout complete": Skipped, "the reason, if one was given". An exercise with nothing logged is
    /// skipped, in the session's order; one with a set logged is not, whatever it had.
    @Test func everyExerciseWithNothingLoggedIsSkippedWithItsReason() throws {
        let summary = try #require(
            summary([logged("row", 1, 165, 8)], skipReasons: ["jump": .itHurt, "row": .machineBusy]))
        #expect(
            summary.skipped == [
                WorkoutSummary.Skip(exercise: Self.squat, reason: nil),
                WorkoutSummary.Skip(exercise: Self.jump, reason: .itHurt),
            ])
    }

    @Test func aWorkoutWithEveryExerciseStartedSkipsNothing() throws {
        let summary = try #require(
            summary([logged("squat", 1, 225, 5), logged("row", 1, 165, 8), logged("jump", 1, nil, 5)]))
        #expect(summary.skipped.isEmpty)
    }
}
