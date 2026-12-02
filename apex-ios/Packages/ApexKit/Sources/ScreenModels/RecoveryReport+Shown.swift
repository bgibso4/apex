import Training

/// How a recovery source's numbers are shown, wherever they are: Home's card, a day's That day, the Program
/// summary's Recovery card.
nonisolated extension RecoveryReport {
    /// "6.2": a strain on the scale the source states it in, to one decimal.
    static func shown(strain: Double) -> String {
        strain.formatted(.number.precision(.fractionLength(1)).locale(.english))
    }

    /// A percentage held to 0 to 100, whatever a source reports.
    static func held(_ percent: Int) -> Int { min(max(percent, 0), 100) }

    /// "84%": a percentage as every card says it, held to its range.
    static func shown(percent: Int) -> String { "\(held(percent))%" }
}
