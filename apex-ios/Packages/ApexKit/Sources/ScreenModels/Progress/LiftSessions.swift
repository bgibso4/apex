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
            Self.estimatedMax(ofSets: entry.record.sets.filter { $0.exerciseID == lift && $0.isLogged }.map(\.values))
                .map { Session(day: entry.day, pounds: $0) }
        }
    }

    /// A session's est. 1RM in pounds, unrounded: the best of its sets of weight and reps (Epley,
    /// `PersonalRecord.estimatedMaxScore`), so a set of no reps or no weight scores nothing. Nil with none. Its one
    /// home: Progress's tiles, and Exercise detail's Now, Best and rows.
    static func estimatedMax(ofSets sets: some Sequence<SetValues>) -> Double? {
        // The score is the est. 1RM times 30 (`PersonalRecord.estimatedMaxScore`).
        topSet(of: sets).map { PersonalRecord.estimatedMaxScore(pounds: $0.pounds, reps: $0.reps) / 30 }
    }

    /// The set of weight and reps with the best est. 1RM, the first on a tie. Nil with none.
    static func topSet(of sets: some Sequence<SetValues>) -> (pounds: Double, reps: Int)? {
        let scored = sets.compactMap { set -> (pounds: Double, reps: Int)? in
            guard let pounds = set.pounds, let reps = set.reps, pounds > 0, reps > 0 else { return nil }
            return (pounds, reps)
        }
        return scored.max {
            PersonalRecord.estimatedMaxScore(pounds: $0.pounds, reps: $0.reps)
                < PersonalRecord.estimatedMaxScore(pounds: $1.pounds, reps: $1.reps)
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
