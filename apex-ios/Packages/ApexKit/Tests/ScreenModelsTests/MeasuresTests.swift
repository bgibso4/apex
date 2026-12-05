import Core
import ScreenModels
import Testing
import Training

/// The one formatter a number with a unit goes through (README "Units"; settings-decisions 2b). The database
/// holds pounds and meters; what is shown follows the two settings.
struct MeasuresTests {
    private let pounds = Measures(Units(weight: .pounds, distance: .miles))
    private let kilograms = Measures(Units(weight: .kilograms, distance: .kilometers))

    @Test func poundsAreShownAsStored() {
        #expect(pounds.weight(225) == "225")
        #expect(pounds.weight(162.5) == "162.5")
        #expect(pounds.weight(2.25) == "2.25")
        #expect(pounds.weight(1_500) == "1500")
        #expect(pounds.weightUnit == "lb")
        #expect(pounds.weightWithUnit(225) == "225 lb")
    }

    @Test func kilogramsAreConvertedToOneDecimal() {
        #expect(kilograms.weight(225) == "102.1")
        #expect(kilograms.weight(45) == "20.4")
        #expect(kilograms.weightUnit == "kg")
        #expect(kilograms.weightWithUnit(225) == "102.1 kg")
    }

    @Test func aWholeKilogramDropsItsDecimal() {
        // 220.462… lb is 100 kg; 0 is 0.
        #expect(kilograms.weight(220.4623) == "100")
        #expect(kilograms.weight(0) == "0")
    }

    @Test func aKilogramThatRoundsUpToAWholeDropsItsDecimal() {
        // 220.4 lb is 99.97 kg.
        #expect(kilograms.weight(220.4) == "100")
        #expect(kilograms.weight(1) == "0.5")
    }

    @Test func aCarrysWeightColumnIsHeadedByItsUnit() {
        #expect(pounds.weightHeading == "Lb")
        #expect(kilograms.weightHeading == "Kg")
    }

    /// A run's distance always shows one decimal, a whole one too (Ben, 2026-12-05: "A run of exactly 3 miles:
    /// 3.0 mi").
    @Test func milesAndKilometersAreShownToOneDecimal() {
        #expect(pounds.distance(5_000) == "3.1")
        #expect(pounds.distance(Measures.meters(3, in: .miles)) == "3.0")
        #expect(pounds.distanceUnit == "mi")
        #expect(pounds.distanceWithUnit(5_000) == "3.1 mi")
        #expect(pounds.distanceWithUnit(Measures.meters(3, in: .miles)) == "3.0 mi")
        #expect(kilograms.distance(5_000) == "5.0")
        #expect(kilograms.distance(8_369) == "8.4")
        #expect(kilograms.distanceUnit == "km")
        #expect(kilograms.distanceWithUnit(0) == "0.0 km")
    }

    /// A distance already in the setting's unit (a trend's week, an average) is written by the same rule.
    @Test func aShownDistanceIsWrittenToOneDecimal() {
        #expect(pounds.distance(shown: 12) == "12.0")
        #expect(pounds.distance(shown: 12.46) == "12.5")
    }

    /// Edit run's distance field opens on the number as typed: "3", never "3.0".
    @Test func aDistanceToEditIsWrittenAsTyped() {
        #expect(pounds.typedDistance(Measures.meters(3, in: .miles)) == "3")
        #expect(pounds.typedDistance(Measures.meters(3.4, in: .miles)) == "3.4")
        #expect(kilograms.typedDistance(5_000) == "5")
    }

    /// A lift's weight keeps dropping a trailing ".0".
    @Test func aWeightStillDropsATrailingZero() {
        #expect(pounds.weight(135) == "135")
        #expect(kilograms.weight(220.462_262_185) == "100")
    }

    @Test func paceFollowsDistance() {
        // 5,000 m in 30:30: 9:49 a mile, 6:06 a kilometer.
        #expect(pounds.pace(seconds: 1_830, meters: 5_000) == "9:49")
        #expect(pounds.paceUnit == "/mi")
        #expect(pounds.paceWithUnit(seconds: 1_830, meters: 5_000) == "9:49 /mi")
        #expect(kilograms.pace(seconds: 1_830, meters: 5_000) == "6:06")
        #expect(kilograms.paceUnit == "/km")
    }

    @Test func paceRoundsToTheSecondAndCarriesIntoTheMinute() {
        // 1,000 m in 359.6 s rounds to 6:00, never 5:60.
        #expect(kilograms.pace(seconds: 359.6, meters: 1_000) == "6:00")
    }

    @Test func noDistanceHasNoPace() {
        #expect(pounds.pace(seconds: 600, meters: 0) == nil)
        #expect(pounds.paceWithUnit(seconds: 600, meters: 0) == nil)
    }

    @Test func theStandardUnitsAreTheMocks() {
        #expect(Units.standard == Units(weight: .pounds, distance: .miles))
    }

    @Test func aWholeWeightIsToTheNearestPoundOrKilogram() {
        #expect(pounds.wholeWeightWithUnit(208.6) == "209 lb")
        #expect(kilograms.wholeWeightWithUnit(208.6) == "95 kg")
        #expect(pounds.wholeWeight(208.6) == "209")
        #expect(kilograms.wholeWeight(208.6) == "95")
    }

    /// A plan's weight is a bar's: to 5 lb, or to 2.5 kg, a half step going up, and stored as the pounds of that
    /// (units plan, NEEDS BEN 1). 70% of 368 lb is 257.6 lb: 260 lb, or 116.8 kg, which is 117.5 kg.
    @Test func aPlannedWeightRoundsToABarsStepInTheShownUnit() {
        #expect(pounds.plannedWeight(percent: 70, of: 368) == 260)
        #expect(pounds.plannedWeight(percent: 70, of: 325) == 230)
        #expect(kilograms.weightWithUnit(kilograms.plannedWeight(percent: 70, of: 368)) == "117.5 kg")
        #expect(abs(kilograms.plannedWeight(percent: 70, of: 368) - 117.5 / 0.453_592_37) < 1e-9)
        // 100% of 220.462… lb is 100 kg exactly; of 223.2 lb, 101.24 kg: 100 kg.
        #expect(kilograms.weightWithUnit(kilograms.plannedWeight(percent: 100, of: 220.462_26)) == "100 kg")
        #expect(kilograms.weightWithUnit(kilograms.plannedWeight(percent: 100, of: 223.2)) == "100 kg")
    }

    @Test func aDistanceKeptAsTypedIsShownInTheSetting() {
        let typed = Measures.meters(3.4, in: .miles)

        #expect(pounds.distanceWithUnit(typed) == "3.4 mi")
        #expect(kilograms.distanceWithUnit(typed) == "5.5 km")
        #expect(kilograms.distanceWithUnit(Measures.meters(5, in: .kilometers)) == "5.0 km")
    }

    @Test func aChartsScaleTakesTheShownDistanceAsAPlainNumber() {
        #expect(abs(pounds.distanceValue(Measures.meters(3.4, in: .miles)) - 3.4) < 1e-9)
        #expect(abs(kilograms.distanceValue(5_000) - 5) < 1e-9)
    }

    @Test func paceOfADistanceKeptAsTyped() {
        // 3.4 mi in 32:00: 9:25 a mile.
        #expect(pounds.paceWithUnit(seconds: 1_920, meters: Measures.meters(3.4, in: .miles)) == "9:25 /mi")
    }

    // MARK: Added load (Ben, 2026-12-05, issue 375: "Added weight, +29 lb")

    private let pullUp = Exercise(id: "weighted-pull-up", name: "Weighted Pull-up", takesWeight: true, load: .added)
    private let squat = Exercise(id: "back-squat", name: "Back Squat", takesWeight: true)

    @Test func anAddedLoadIsSignedAndATotalIsNot() {
        #expect(pounds.load(29, as: .added) == "+29")
        #expect(pounds.loadWithUnit(29, as: .added) == "+29 lb")
        #expect(pounds.load(260, as: .total) == "260")
        #expect(pounds.loadWithUnit(260, as: .total) == "260 lb")
    }

    @Test func nothingAddedReadsPlusZero() {
        #expect(pounds.loadWithUnit(0, as: .added) == "+0 lb")
    }

    @Test func anAddedLoadInKilogramsIsConvertedOrKeptAsTyped() {
        #expect(kilograms.loadWithUnit(45, as: .added) == "+20.4 kg")
        #expect(kilograms.load(44.09, typed: 20, as: .added) == "+20")
    }
}
