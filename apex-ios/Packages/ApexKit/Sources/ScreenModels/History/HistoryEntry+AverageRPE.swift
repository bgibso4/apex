nonisolated extension Collection where Element == HistoryEntry {
    /// The mean of the workouts' average RPEs (`WorkoutSummary.averageRPE`), of those rated: the Avg RPE of the
    /// Program summary, of a week on Progress and of a block's So far. Nil when none was rated.
    var averageRPE: Double? {
        let rated = compactMap(\.summary.averageRPE)
        return rated.isEmpty ? nil : rated.reduce(0, +) / Double(rated.count)
    }
}
