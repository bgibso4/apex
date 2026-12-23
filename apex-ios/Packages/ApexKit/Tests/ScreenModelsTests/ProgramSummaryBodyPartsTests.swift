import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary's Body part balance (design/export/app/summary.dc.html; summary-decisions 3b and turns 4
/// and 5; plan 2026-12-02-program-summary, 15d): the run's working sets by group, then by muscle under each, on
/// the sample Pillars run from Monday 2026-08-03, seen on Monday 2026-10-19.
struct ProgramSummaryBodyPartsTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    /// A group counts a logged set once, whichever of its muscles moved it; a muscle counts every set it was a
    /// primary mover of (NEEDS BEN 21). Groups and muscles most sets first, a tie in their own order; a bar is a
    /// share of the largest group. An exercise with no muscles (the demo's Walking Lunge) counts nowhere.
    @Test func setsAreCountedByGroupThenMuscle() throws {
        try done(
            week: 1,
            session: "lower-strength-squat",
            sets: [
                "back-squat": [1: lift(200, 5), 2: lift(200, 5)],
                "romanian-deadlift": [1: lift(135, 8)],
                "walking-lunge": [1: lift(40, 10)],
            ])
        try done(
            week: 1,
            session: "upper-strength-heavy-pull",
            sets: [
                "barbell-row": [1: lift(135, 8), 2: lift(135, 8), 3: lift(135, 8)],
                "overhead-press": [1: lift(95, 6)],
                "plyo-push-up": [1: SetValues(reps: 8)],
            ])

        let rows = try summary(on: home()).bodyParts

        // The row moves Biceps and Plyo Push-up Front delts (card 18), so Arms leads.
        #expect(rows.map(\.name) == ["Arms", "Back", "Legs", "Shoulders", "Chest"])
        #expect(rows.map(\.sets) == [5, 4, 3, 2, 1])
        let arms = try #require(rows.first)
        #expect(arms.share == 1)
        #expect(arms.muscles.map(\.name) == ["Biceps", "Triceps"])
        #expect(arms.muscles.map(\.sets) == [3, 2])
        let back = rows[1]
        #expect(back.share == 0.8)
        #expect(back.muscles.map(\.name) == ["Lats", "Upper back", "Lower back"])
        #expect(back.muscles.map(\.sets) == [3, 3, 1])
        #expect(back.muscles.map(\.share) == [0.6, 0.6, 0.2])
        let legs = rows[2]
        #expect(legs.share == 0.6)
        #expect(legs.muscles.map(\.name) == ["Glutes", "Quads", "Hamstrings"])
        #expect(legs.muscles.map(\.sets) == [3, 2, 1])
    }

    /// Chest and Core are one muscle each, drawn with nothing under them; a group of several shows the one it
    /// trained.
    @Test func aGroupOfOneMuscleHasNoRowsUnderIt() throws {
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["plyo-push-up": [1: SetValues(reps: 8)]])

        let rows = try summary(on: home()).bodyParts

        #expect(rows.map(\.name) == ["Chest", "Shoulders", "Arms"])
        #expect(rows[0].muscles.isEmpty)
        #expect(rows[1].muscles.map(\.name) == ["Front delts"])
        #expect(rows[2].muscles.map(\.name) == ["Triceps"])
    }

    /// Core holds Obliques too now (the catalogue page, 2026-12-22, "Properties"), yet a group whose only muscle
    /// with sets is its namesake still draws nothing under it.
    @Test func aGroupThatTrainedOnlyItsNamesakeHasNoRowsUnderIt() throws {
        try fixture.store.edit("pallof-press", to: ExerciseFields(name: "Pallof Press", muscles: [.core]))
        try done(week: 1, session: "lower-strength-squat", sets: ["pallof-press": [1: SetValues(reps: 10)]])

        let rows = try summary(on: home()).bodyParts

        #expect(rows.map(\.name) == ["Core"])
        #expect(rows[0].muscles.isEmpty)
    }

    /// A working set is a logged one: a set with numbers and no tick counts nowhere.
    @Test func aSetNotLoggedIsNotCounted() throws {
        let start = fixture.clock.now
        try fixture.store.startWorkout(week: 1, sessionID: "lower-strength-squat", at: start, in: .gmt)
        try fixture.store.logSet(exerciseID: "back-squat", number: 1, values: lift(200, 5), at: start, in: .gmt)
        try fixture.store.saveSets(exerciseID: "back-squat", [2: lift(200, 5)])
        try fixture.store.finishWorkout(at: start.addingTimeInterval(3600))

        let rows = try summary(on: home()).bodyParts

        #expect(rows.map(\.name) == ["Legs"])
        #expect(rows.map(\.sets) == [1])
        #expect(rows[0].muscles.map(\.sets) == [1, 1])
    }

    /// Ben, 2026-12-03 (decisions page, card 19, "No, leave both out"): conditioning (SkiErg, Sprints) and mobility
    /// (Hip Mobility Flow, 90/90) count toward no body part; a squat beside them still does.
    @Test func mobilityAndConditioningCountNowhere() throws {
        try done(
            week: 1,
            session: "lower-strength-squat",
            sets: [
                "back-squat": [1: lift(200, 5)],
                "skierg-intervals": [1: SetValues(meters: 250)],
                "sprints": [1: SetValues(meters: 80)],
                "90-90-hip-ir-lift-off": [1: SetValues(reps: 8)],
                "hip-mobility-flow": [1: SetValues(seconds: 390)],
            ])

        let rows = try summary(on: home()).bodyParts

        #expect(rows.map(\.name) == ["Legs"])
        #expect(rows.map(\.sets) == [1])
        #expect(rows[0].muscles.map(\.name) == ["Quads", "Glutes"])
    }

    /// A run with no set logged has no balance, and the page leaves the card out.
    @Test func noSetsNoRows() throws {
        #expect(try summary(on: home()).bodyParts.isEmpty)
    }
}
