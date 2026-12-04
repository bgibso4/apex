import Training

/// One logged run in words, as History's folded line, Calendar's run line and Session detail's row draw it: its
/// kind ("Run", the only cardio there is: Settings' Cardio focus has only Running) and "3.1 mi · 28 min".
public nonisolated struct CardioLine: Equatable, Sendable {
    /// "Run".
    public let kind: String
    /// "3.1 mi · 28 min": the distance in the Distance setting, the minutes rounded and at least 1, as a workout's
    /// (`WorkoutRecord.minutes`).
    public let detail: String

    package init(_ run: LoggedRun, measures: Measures) {
        kind = "Run"
        let minutes = max(1, Int((Double(run.seconds) / 60).rounded()))
        detail = "\(measures.distanceWithUnit(run.meters)) · \(minutes) min"
    }
}
