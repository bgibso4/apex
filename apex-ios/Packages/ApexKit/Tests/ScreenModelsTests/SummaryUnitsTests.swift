import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary in the Weight setting (README "Units"; units plan U4). The run is the sample Pillars from
/// Monday 2026-08-03, seen on Monday 2026-10-19. In pounds every number is as `ProgramSummaryTests` and
/// `ProgramSummaryRecordsTests` say; here, the same in kilograms.
struct SummaryUnitsTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    /// Main lifts: the first and last heaviest sets and the change, to one decimal.
    @Test func mainLiftsAreInKilograms() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(250, 5)]])
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(35, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(300, 5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(30, 5)]])
        try fixture.store.setWeightUnit(.kilograms)

        let lifts = try summary(on: home()).mainLifts

        // 250 → 300 lb, +50; 35 → 30 lb, −5.
        #expect(lifts.map { [$0.start, $0.end] } == [["113.4", "136.1"], ["+15.9", "+13.6"]])
        #expect(lifts.map(\.change) == [.gain("+22.7"), .loss("−2.3")])
    }

    /// Sets typed in kilograms read as typed, never their pounds back to one decimal (issue 262, 4), and so does
    /// the change between two typed: 100 → 102.5 kg, "+2.5". A start typed in pounds has no kilograms to show: it
    /// and the change from it stay converted.
    @Test func mainLiftsTypedInKilogramsReadAsTyped() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: Self.typed(100)]])
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: lift(35, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: Self.typed(102.5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["weighted-pull-up": [1: Self.typed(16.25)]])
        try fixture.store.setWeightUnit(.kilograms)

        let lifts = try summary(on: home()).mainLifts

        // 35 lb is 15.88 kg, so 16.25 kg is 0.37 kg on: "+0.4".
        #expect(lifts.map { [$0.start, $0.end] } == [["100", "102.5"], ["+15.9", "+16.25"]])
        #expect(lifts.map(\.change) == [.gain("+2.5"), .gain("+0.4")])
    }

    /// A loss between two sets typed in kilograms is their typed difference too: 101.25 → 100 kg, "−1.25".
    @Test func aLossTypedInKilogramsReadsAsTyped() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: Self.typed(101.25)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: Self.typed(100)]])
        try fixture.store.setWeightUnit(.kilograms)

        let squat = try #require(try summary(on: home()).mainLifts.first)

        #expect([squat.start, squat.end] == ["101.25", "100"])
        #expect(squat.change == .loss("−1.25"))
    }

    /// `kilograms` as typed, beside the pounds it is, × 5.
    private static func typed(_ kilograms: Double) -> SetValues {
        SetValues(pounds: kilograms / 0.453_592_37, reps: 5, kilograms: kilograms)
    }

    /// The est. 1RMs to the whole kilogram, with the unit, risen by the whole kilograms shown.
    @Test func estimatedMaxesAreInKilograms() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 1, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(100, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(220, 5)]])
        try done(week: 2, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: lift(110, 5)]])
        try fixture.store.setWeightUnit(.kilograms)

        let records = try summary(on: home()).records

        // Back Squat 233.3 → 256.7 lb: 106 → 116 kg. Barbell Row 116.7 → 128.3 lb: 53 → 58 kg.
        #expect(
            records.estimatedMaxes.map { [$0.name, $0.value, $0.rise] } == [
                ["Back Squat", "116 kg", "+10"],
                ["Barbell Row", "58 kg", "+5"],
            ])
    }

    /// A rise under one whole kilogram reads "+<1", as the Program review's does (`Measures.wholeGain`), never "+0".
    @Test func aRiseUnderOneKilogramIsUnderOne() throws {
        // 200 × 5 is 233.3 lb, 220 × 2 is 234.7 lb: both 106 kg.
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(220, 2)]])
        try fixture.store.setWeightUnit(.kilograms)

        let records = try summary(on: home()).records

        #expect(records.estimatedMaxes.map(\.rise) == ["+<1"])
    }

    /// A rep record's weight, to one decimal.
    @Test func repRecordsAreInKilograms() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        try done(week: 2, session: "lower-strength-squat", sets: ["back-squat": [1: lift(207.5, 3)]])
        try fixture.store.setWeightUnit(.kilograms)

        let records = try summary(on: home()).records

        #expect(records.repRecords.map(\.weight) == ["94.1"])
    }

    /// The setting is part of the summary's read: failing, the page fails, never pounds in its place.
    @Test func aFailedReadOfTheSettingIsAFailure() throws {
        try done(week: 1, session: "lower-strength-squat", sets: ["back-squat": [1: lift(200, 5)]])
        let storage = FailingStorage(fixture.store)
        storage.failsUnitsRead = true

        let home = home(storage)
        home.openSummary()

        guard case .summary(let model) = home.path.last, case .failed = model.page else {
            Issue.record("The summary passed off a failed read: \(home.path)")
            return
        }
    }
}
