/// The weight a program plans for a main lift: a percentage of the lift's est. 1RM, as a weight a bar can be
/// loaded to.
public enum PlannedWeight {
    /// Planned weights go in steps of 5 lb. The design states no rule; every weight the preview demo draws is this
    /// one (design/export/app/preview.dc.html).
    private static let step = 5.0
    private static let wholePercent = 100.0
    /// Planned weights in kilograms go in steps of 2.5 kg, as 5 lb in pounds (units plan, NEEDS BEN 1).
    private static let kilogramStep = 2.5

    /// `percent` of `max`, in pounds, to the nearest step, a half going up.
    public static func pounds(percent: Double, of max: Double) -> Int {
        // One division: 70% of 325 lb is then 45.5 steps exactly. Through 0.7 it is a hair under, and rounds down.
        let steps = (percent * max / (wholePercent * step)).rounded(.toNearestOrAwayFromZero)
        return Int(steps * step)
    }

    /// `kilograms` to the nearest 2.5 kg, a half going up: a planned weight shown in kilograms.
    public static func kilograms(_ kilograms: Double) -> Double {
        (kilograms / kilogramStep).rounded(.toNearestOrAwayFromZero) * kilogramStep
    }
}
