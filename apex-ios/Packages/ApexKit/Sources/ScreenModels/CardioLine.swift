import Training

/// One logged run in words, as History's folded line, Calendar's run line and Session detail's row draw it: its
/// kind ("Run", the only cardio there is: Settings' Cardio focus has only Running) and "3.1 mi · 28 min".
public nonisolated struct CardioLine: Equatable, Sendable {
    /// "Run".
    public let kind: String
    /// "3.1 mi · 28 min": the distance in the Distance setting, the minutes rounded and at least 1, as a workout's
    /// (`WorkoutRecord.minutes`).
    public let detail: String

    /// A run's kind: what a run's own row in History is titled, and what its search matches.
    static let runKind = "Run"

    package init(_ run: LoggedRun, measures: Measures) {
        kind = Self.runKind
        let minutes = max(1, Int((Double(run.seconds) / 60).rounded()))
        detail = "\(measures.distanceWithUnit(run.meters)) · \(minutes) min"
    }
}
