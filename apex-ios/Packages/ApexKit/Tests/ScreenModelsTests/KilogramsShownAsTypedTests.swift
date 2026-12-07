import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A set typed in kilograms is shown as typed wherever its own weight is shown again, never its pounds converted to
/// one decimal (Ben, 2026-12-03, issue 262, 4; rev1's note on #324): Workout complete's rep record, the Program
/// summary's rep records, and Exercise detail's rep records, set rows and graph readouts. 101.25 kg is 223.2 lb,
/// which converted back would read "101.3".
struct KilogramsShownAsTypedTests: SummaryTesting {
    let fixture: LiveFixture

    private static let measures = Measures(Units(weight: .kilograms, distance: .miles))

    init() throws {
        fixture = try LiveFixture()
    }

    /// `kilograms` as typed × `reps`, and the pounds it is.
    private static func typed(_ kilograms: Double, _ reps: Int) -> SetValues {
        SetValues(pounds: kilograms / 0.453_592_37, reps: reps, kilograms: kilograms)
    }

    private static func session(_ iso: String, _ sets: [SetValues]) throws -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: try #require(Day(iso: iso)),
            sets: sets,
            rpe: 8,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: measures)
    }

    @Test func workoutCompletesRepRecordIsAsTyped() throws {
        try fixture.lastWeek(["weighted-pull-up": [1: SetValues(pounds: 42.5, reps: 8)]])
        try fixture.store.setWeightUnit(.kilograms)
        let (app, live) = try fixture.started()
        // 20.25 kg × 5 is 44.6 lb: over 42.5 for 5 reps, under its est. 1RM.
        try fixture.store.logSet(
            exerciseID: "weighted-pull-up", number: 1, values: Self.typed(20.25, 5), at: fixture.clock.now, in: .gmt)
        live.confirmFinish()

        let complete = try #require(app.workout.complete)
        #expect(complete.records.map(\.value) == ["20.25 kg"])
    }

    @Test func theSummarysRepRecordIsAsTyped() throws {
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: Self.typed(94.25, 3)]])
        try fixture.store.setWeightUnit(.kilograms)

        #expect(try summary(on: home()).records.repRecords.map(\.weight) == ["94.25"])
    }

    @Test func exerciseDetailsRepRecordIsAsTyped() throws {
        let sessions = [
            try Self.session("2026-08-17", [Self.typed(101.25, 5)]),
            try Self.session("2026-08-10", [Self.typed(100, 5)]),
        ]
        let records = RepRecords(
            of: sessions, today: try #require(Day(iso: "2026-08-20")), measures: Self.measures, load: .total)

        #expect(records.standing.map(\.weightText) == ["101.25"])
        #expect(records.history.map(\.weightText) == ["101.25", "100"])
    }

    @Test func aSessionsSetsLineIsAsTyped() throws {
        let alike = try Self.session("2026-08-17", [Self.typed(101.25, 5), Self.typed(101.25, 5)])
        let range = try Self.session("2026-08-17", [Self.typed(100, 5), Self.typed(101.25, 5)])

        #expect(alike.setsLine == "2 × 5 · 101.25 kg")
        #expect(range.setsLine == "5, 5 · 100–101.25 kg")
    }

    @Test func theGraphsReadoutsAreAsTyped() throws {
        let session = try Self.session("2026-08-17", [Self.typed(101.25, 5), Self.typed(90.5, 8)])
        let days = try #require(Day(iso: "2026-08-01"))...(try #require(Day(iso: "2026-08-31")))

        let trend = TrendSeries(of: [session], runs: [], over: days, measures: Self.measures)
        let weight = WeightSeries(of: [session], runs: [], over: days, measures: Self.measures)

        #expect(trend.readout(of: .session(0)).context == "Top set 101.25 × 5")
        #expect(weight.bars.first?.readout.value == "101.25")
    }

    /// All exercises' best: the heaviest set, as typed.
    @Test func theExercisesListsBestIsAsTyped() {
        let best = ExerciseFigures.best(of: [Self.typed(100, 5), Self.typed(101.25, 3)], in: Self.measures)
        #expect(best?.value == "101.25")
    }
}
