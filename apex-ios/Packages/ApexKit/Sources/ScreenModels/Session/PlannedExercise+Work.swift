import Training

nonisolated extension PlannedExercise {
    /// "4 × 5": the week's sets and reps, seconds or meters (Session detail's target line); "4×5" with `by` "×", as
    /// Progression writes work (the Accessories sheet).
    func work(by times: String = " × ") -> String {
        switch amount {
        case .reps(let reps): "\(sets)\(times)\(reps)"
        case .seconds(let seconds): "\(sets)\(times)\(seconds) s"
        case .toFailure: "\(sets)\(times)\(SessionPlan.toFailure)"
        case .meters(let meters): "\(sets)\(times)\(meters) m"
        case .round: sets == 1 ? "1 round" : "\(sets) rounds"
        }
    }
}
