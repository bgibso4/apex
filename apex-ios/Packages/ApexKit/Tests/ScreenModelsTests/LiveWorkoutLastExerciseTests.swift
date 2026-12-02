import Foundation
import ScreenModels
import Store
import Testing
import Training

/// The live workout's end, against the real store in memory (`LiveFixture`: the Workout demo's Upper Strength ·
/// Heavy Pull, which has a post-workout part): what the last rating does.
struct LiveWorkoutLastExerciseTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
    }

    private func started() throws -> (AppModel, LiveWorkoutModel) {
        try fixture.started()
    }

    /// The workout's last exercise rated: the card closes and the Post-workout part shows by itself (Ben,
    /// 2026-12-01: "it should immediately switch you over to that post-workout tab after you fill in the RPE").
    @Test func theLastRatingOpensThePostWorkoutPart() throws {
        let (_, live) = try started()
        live.show(.exercises)
        let last = try #require(live.workout.exercises.last)
        try logEverySet(of: live.workout.exercises.dropLast())
        try logEverySet(of: [last])
        #expect(live.workout.firstUnfinished == nil)
        live.open(last.exercise.id)

        live.rate(last.exercise.id, rpe: 8)
        live.ratingLetGo(last.exercise.id)

        #expect(live.openExercise == nil)
        #expect(live.part == .postWorkout)
    }

    /// A rating with an exercise left hands on to it and stays on the exercises.
    @Test func aRatingWithAnExerciseLeftStaysOnTheExercises() throws {
        let (_, live) = try started()
        live.show(.exercises)
        let first = try #require(live.workout.exercises.first)
        try logEverySet(of: [first])
        live.open(first.exercise.id)

        live.rate(first.exercise.id, rpe: 8)
        live.ratingLetGo(first.exercise.id)

        #expect(live.part == .exercises)
        #expect(live.openExercise != nil)
    }

    /// Every set of `entries` logged and rated, straight in the store (the bell brings it to the workout).
    private func logEverySet(of entries: some Sequence<LiveWorkout.Entry>) throws {
        var moment = fixture.clock.now
        for entry in entries {
            for row in entry.rows {
                var values = row.values
                if entry.exercise.takesWeight, values.pounds == nil { values.pounds = 50 }
                if values.reps == nil, values.seconds == nil, values.meters == nil { values.reps = 8 }
                moment.addTimeInterval(60)
                try store.logSet(
                    exerciseID: entry.exercise.id, number: row.number, values: values, at: moment, in: .gmt)
            }
            try store.rate(exerciseID: entry.exercise.id, rpe: 8)
        }
    }
}
