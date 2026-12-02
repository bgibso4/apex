import Core
import Training

/// A lift's sessions: every finished workout that logged a set of weight and reps of it, each with the best est.
/// 1RM among those sets (plan 2026-12-02-progress, rules 5 and 6).
package nonisolated struct LiftSessions: Equatable, Sendable {
    package struct Session: Equatable, Sendable {
        package let day: Day
        /// The session's best est. 1RM, unrounded.
        let pounds: Double

        package init(day: Day, pounds: Double) {
            self.day = day
            self.pounds = pounds
        }
    }

    /// The oldest first.
    package let sessions: [Session]

    // periphery:ignore - the Mac tests' way in: a lift's sessions from days and pounds, with no store behind them
    package init(_ sessions: [Session]) {
        self.sessions = sessions
    }

    /// The sessions of `lift` among `entries`, History's read, which is newest first.
    init(of lift: Exercise.ID, in entries: [HistoryEntry]) {
        sessions = entries.reversed().compactMap { entry in
            let scores = entry.record.sets.filter { $0.exerciseID == lift && $0.isLogged }.compactMap { set in
                set.values.pounds.flatMap { pounds in
                    set.values.reps.map { PersonalRecord.estimatedMaxScore(pounds: pounds, reps: $0) }
                }
            }
            // The score is the est. 1RM times 30 (`PersonalRecord.estimatedMaxScore`).
            return scores.max().flatMap { $0 > 0 ? Session(day: entry.day, pounds: $0 / 30) : nil }
        }
    }

    /// The lift's est. 1RM over `days`: the mean of its best three sessions there. Nil with none.
    package func estimatedMax(in days: ClosedRange<Day>) -> Double? {
        Self.estimatedMax(of: sessions.filter { days.contains($0.day) })
    }

    /// The sessions on a day of `days`, the oldest first; with `bucket`, only the best of each of its slots.
    func inside(_ days: ClosedRange<Day>, bestOfEach bucket: ProgressBucket?) -> [Session] {
        let held = sessions.filter { days.contains($0.day) }
        guard let bucket, bucket != .week else { return held }
        let slots = Dictionary(grouping: held) { bucket.slot(of: $0.day, from: days.lowerBound) ?? 0 }
        return slots.keys.sorted().compactMap { slot in slots[slot]?.max { $0.pounds < $1.pounds } }
    }

    /// The mean of the best three of `sessions`; of the one or two there are, with fewer.
    static func estimatedMax(of sessions: some Sequence<Session>) -> Double? {
        let best = sessions.map(\.pounds).sorted(by: >).prefix(3)
        return best.isEmpty ? nil : best.reduce(0, +) / Double(best.count)
    }
}
