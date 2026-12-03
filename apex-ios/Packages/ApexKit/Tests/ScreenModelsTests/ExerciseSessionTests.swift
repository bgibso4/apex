import Core
import Foundation
import ScreenModels
import Testing
import Training

/// A session's row on Exercise detail and its Sessions page (APEX README, "Exercise session rows"; exercise turn
/// 21a; plan 2026-12-02-exercise-detail, rule 2).
struct ExerciseSessionTests {
    private func session(
        _ sets: [(Double?, Int?)], rpe: Int? = 8, deload: Bool = false, record: Bool = false
    ) -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: day("2026-11-10"),
            sets: sets.map { SetValues(pounds: $0.0, reps: $0.1) },
            rpe: rpe,
            program: "Pillars",
            isDeload: deload,
            hasRecord: record,
            measures: .standard
        )
    }

    /// Every set alike: "4 × 8 · 270 lb".
    @Test func setsAllAlikeAreCounted() {
        #expect(session([(270, 8), (270, 8), (270, 8), (270, 8)]).setsLine == "4 × 8 · 270 lb")
    }

    /// One weight, reps that differ: each set, so a missed rep is not hidden.
    @Test func repsThatDifferAreEachWritten() {
        #expect(session([(270, 8), (270, 8), (270, 8), (270, 7)]).setsLine == "8, 8, 8, 7 · 270 lb")
    }

    /// Weights that differ: the reps, then the lightest to the heaviest.
    @Test func weightsThatDifferAreARange() {
        #expect(session([(270, 8), (285, 8), (277.5, 6)]).setsLine == "8, 8, 6 · 270–285 lb")
    }

    /// Sets of no weight: the reps alone.
    @Test func setsOfNoWeightAreRepsAlone() {
        #expect(session([(nil, 12), (nil, 12), (nil, 12)]).setsLine == "3 × 12")
        #expect(session([(nil, 12), (nil, 10)]).setsLine == "12, 10")
    }

    /// Sets with no reps logged are not reps: with none, the line counts the sets.
    @Test func setsOfNoRepsAreCounted() {
        #expect(session([(270, nil), (270, nil), (270, nil)]).setsLine == "3 sets · 270 lb")
        #expect(session([(nil, nil)]).setsLine == "1 set")
        #expect(session([(270, 8), (270, nil)]).setsLine == "1 × 8 · 270 lb")
    }

    /// A set of no weight among weighted ones changes neither the reps nor the weight.
    @Test func aSetOfNoWeightLeavesTheLineAlike() {
        #expect(session([(270, 8), (nil, 8)]).setsLine == "2 × 8 · 270 lb")
        #expect(session([(270, 8), (nil, 7)]).setsLine == "8, 7 · 270 lb")
    }

    /// Under the sets: the RPE and the program, and Deload in a deload week (21a); an accessory's RPE is its
    /// number, so its line is the program.
    @Test func theLineUnderSaysRPEAndTheProgram() {
        #expect(session([(270, 8)]).meta(isMainLift: true) == "RPE 8 · Pillars")
        #expect(session([(270, 8)], deload: true).meta(isMainLift: true) == "RPE 8 · Pillars · Deload")
        #expect(session([(270, 8)], rpe: nil).meta(isMainLift: true) == "Pillars")
        #expect(session([(40, 12)]).meta(isMainLift: false) == "Pillars")
    }

    /// The number at the right: the session's est. 1RM for a main lift (its best set, Epley), its RPE for an
    /// accessory, "–" (the app's no-value mark) when unrated.
    @Test func theNumberIsTheEstimatedMaxOrTheRPE() {
        // 270 × 8: 270 × 38 / 30 = 342; 275 × 7 = 339.2.
        #expect(session([(270, 8), (275, 7)]).number(isMainLift: true) == "342")
        #expect(session([(40, 12)], rpe: 8).number(isMainLift: false) == "8")
        #expect(session([(40, 12)], rpe: nil).number(isMainLift: false) == "–")
    }

    /// The date tile: the weekday over the day.
    @Test func theTileIsTheWeekdayOverTheDay() {
        let row = session([(270, 8)])
        #expect(row.weekday == "Tue")
        #expect(row.dayOfMonth == "10")
    }
}
