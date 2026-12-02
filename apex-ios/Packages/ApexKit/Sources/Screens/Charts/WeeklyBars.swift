/// A Progress training tile's bars: one per week (6M) or per month (1Y), the deload ones darker, the one under way
/// outlined, and the dashed average (APEX README, Progress; mock `prog_training_6M.png`).
nonisolated struct WeeklyBars: Sendable, Equatable {
    enum Kind: Sendable, Equatable {
        case normal, deload, thisWeek
    }

    struct Bar: Sendable, Identifiable, Equatable {
        let id: Int
        let value: Double
        let kind: Kind
    }

    let bars: [Bar]

    /// Over the finished bars: the one under way is not yet a whole week.
    var average: Double {
        let done = bars.filter { $0.kind != .thisWeek }.map(\.value)
        return done.isEmpty ? 0 : done.reduce(0, +) / Double(done.count)
    }

    /// The top of the scale: the tallest bar.
    var peak: Double { bars.map(\.value).max() ?? 1 }
}
