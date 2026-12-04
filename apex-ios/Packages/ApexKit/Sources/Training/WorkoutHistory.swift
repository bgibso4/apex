/// Every finished workout there is (`HistoryStorage.history()`): each run's, beside its run, and those done
/// without a program, apart, so a run's workouts never hold one of no run.
public struct WorkoutHistory: Equatable, Sendable {
    /// Every run with a finished workout, as `history()` orders them.
    public let runs: [RunHistory]
    /// Finished workouts of no program, by when each started.
    public let withoutProgram: [WorkoutRecord]

    public init(runs: [RunHistory], withoutProgram: [WorkoutRecord] = []) {
        self.runs = runs
        self.withoutProgram = withoutProgram
    }

    /// Every finished workout, of a run or not: what a day's runs fold into (`CardioFold`).
    public var workouts: [WorkoutRecord] { runs.flatMap(\.workouts) + withoutProgram }
}
