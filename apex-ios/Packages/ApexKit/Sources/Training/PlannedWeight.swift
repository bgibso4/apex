/// The weight a program plans for a main lift: a percentage of the lift's est. 1RM, as a weight a bar can be
/// loaded to.
public enum PlannedWeight {
    /// Planned weights go in steps of 5 lb. The design states no rule; every weight the preview demo draws is this
    /// one (design/export/app/preview.dc.html).
    private static let step = 5.0
    private static let wholePercent = 100.0

    /// `percent` of `max`, in pounds, to the nearest step, a half going up.
    public static func pounds(percent: Double, of max: Double) -> Int {
        // One division: 70% of 425 lb is then 59.5 steps exactly. Through 0.7 it is a hair under, and rounds down.
        let steps = (percent * max / (wholePercent * step)).rounded(.toNearestOrAwayFromZero)
        return Int(steps * step)
    }
}
