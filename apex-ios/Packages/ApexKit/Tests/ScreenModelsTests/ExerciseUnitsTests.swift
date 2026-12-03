import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Exercise detail, Progress and All exercises in the Weight setting (README "Units"; units plan U1). The run is the
/// sample Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20; every squat set is `pounds` × 5. In pounds
/// every number is as the screens' own tests say; here, the same numbers in kilograms.
struct ExerciseUnitsTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func squat() throws -> Exercise {
        try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
    }

    /// Three squat sessions, 300, 310 and 320 lb × 5: est. 1RMs 350, 361.7 and 373.3 lb; then kilograms.
    private func threeWeeksInKilograms() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 7)
        try squat(week: 2, on: "2026-08-10", 310, rpe: 8)
        try squat(week: 3, on: "2026-08-17", 320, rpe: 8)
        try fixture.store.setWeightUnit(.kilograms)
    }

    private func detailPage(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailPage {
        let model = home(storage).programs.exerciseDetail(of: try squat())
        guard case .loaded(let page) = model.page else { throw NoPage(page: "\(model.page)") }
        return page
    }

    /// Now, Best and the sessions' est. 1RMs to the whole kilogram; the sets to one decimal.
    @Test func exerciseDetailsNumbersAreInKilograms() throws {
        try threeWeeksInKilograms()
        let page = try detailPage()

        #expect(page.unit == "kg")
        // The mean of 350, 361.7 and 373.3 lb: 164.1 kg.
        #expect(page.now == "164")
        #expect(page.best == "169 · Aug 17")
        let newest = try #require(page.sessions.first)
        #expect(newest.number(isMainLift: true) == "169")
        #expect(newest.setsLine.hasSuffix(" · 145.1 kg"))
    }

    /// The rep records' weights and what each beat by, in kilograms.
    @Test func repRecordsAreInKilograms() throws {
        try threeWeeksInKilograms()
        let records = try detailPage().records

        let standing = try #require(records.standing.first)
        #expect(standing.weightText == "145.1")
        #expect(standing.unit == "kg")
        // 320 over 310 lb: 4.5 kg.
        #expect(standing.gainText == "+4.5")
        #expect(records.history.last?.gainText == "First")
    }

    /// The est. 1RM graph's lines fall on round kilograms, labelled in kilograms; its readout in kilograms.
    @Test func theGraphsScaleIsOnRoundKilograms() throws {
        try threeWeeksInKilograms()
        let trend = try #require(try detailPage().trend)

        // The bests run 158.8 to 169.3 kg: lines at 150, 160 and 170.
        #expect(trend.scale.map(trend.label(ofLine:)) == ["150", "160", "170"])
        let readout = trend.readout(of: .session(trend.sessions.count - 1))
        #expect(readout.value == "169")
        #expect(readout.context.hasSuffix("Top set 145.1 × 5 · PR"))
    }

    /// An accessory's Weight card: its numbers, its change with the unit, and lines on round kilograms.
    @Test func theWeightCardIsInKilograms() {
        let measures = Measures(Units(weight: .kilograms, distance: .miles))
        func session(_ date: String, _ pounds: Double) -> ExerciseSession {
            ExerciseSession(
                workoutID: UUID(),
                day: day(date),
                sets: [SetValues(pounds: pounds, reps: 12)],
                rpe: 8,
                program: "Pillars",
                isDeload: false,
                hasRecord: false,
                measures: measures)
        }
        let series = WeightSeries(
            of: [session("2026-10-20", 37.5), session("2026-10-06", 35)],
            runs: [],
            over: day("2026-10-01")...day("2026-10-31"),
            measures: measures)

        #expect(series.unit == "kg")
        #expect(series.latest.value == "17")
        #expect(series.change == PercentChange(text: "+1.1 kg", isGain: true))
        #expect(series.scale.map(measures.wholeWeight) == ["10", "15", "20"])
    }

    /// Progress's tile and Recent PRs in kilograms.
    @Test func progressIsInKilograms() throws {
        try threeWeeksInKilograms()
        let page = try page(model())

        let tile = try #require(page.lifts.first { $0.exercise.id == "back-squat" })
        #expect(tile.value == "164")
        #expect(tile.unit == "kg")
        // 320 × 5: 373.3 lb, 169 kg.
        #expect(page.records.first?.value == "169 kg")
    }

    /// All exercises' best weight in kilograms; a distance stays in meters (issue 262, 3).
    @Test func allExercisesBestIsInKilograms() throws {
        try threeWeeksInKilograms()
        let model = home().programs.allExercises()

        let row = try #require(model.sections.flatMap(\.rows).first { $0.id == "back-squat" })
        #expect(row.best == ExerciseRow.Best(value: "145.1", unit: "kg"))
        let kilograms = Measures(Units(weight: .kilograms, distance: .kilometers))
        #expect(ExerciseFigures.best(of: [SetValues(meters: 250)], in: kilograms) == .init(value: "250", unit: "m"))
    }

    /// Settings' switch rings the storage bell: each screen, already read in pounds, shows kilograms when next shown.
    @Test func aChangeInSettingsShowsWhenNextShown() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 7)
        let progress = model()
        let detail = home().programs.exerciseDetail(of: try squat())
        let exercises = home().programs.allExercises()
        #expect(try page(progress).lifts.first { $0.exercise.id == "back-squat" }?.unit == "lb")

        try fixture.store.setWeightUnit(.kilograms)
        progress.storageChanged()
        detail.storageChanged()
        exercises.storageChanged()
        progress.appear()
        detail.appear()
        exercises.appear()

        #expect(try page(progress).lifts.first { $0.exercise.id == "back-squat" }?.unit == "kg")
        guard case .loaded(let shown) = detail.page else { throw NoPage(page: "\(detail.page)") }
        #expect(shown.unit == "kg")
        // 300 × 5: 350 lb, 159 kg.
        #expect(shown.now == "159")
        #expect(exercises.sections.flatMap(\.rows).first { $0.id == "back-squat" }?.best?.unit == "kg")
    }

    /// The setting is part of each screen's read: failing, the screen shows the failure, never pounds in its place.
    @Test func aFailedReadOfTheSettingIsShownAsAFailure() throws {
        try threeWeeksInKilograms()
        let storage = FailingStorage(fixture.store)
        storage.failsUnitsRead = true

        guard case .failed? = model(storage).page else {
            Issue.record("Progress passed off a failed read")
            return
        }
        guard case .failed = home(storage).programs.exerciseDetail(of: try squat()).page else {
            Issue.record("Exercise detail passed off a failed read")
            return
        }
        guard case .failed = home(storage).programs.allExercises().page else {
            Issue.record("All exercises passed off a failed read")
            return
        }
    }
}
