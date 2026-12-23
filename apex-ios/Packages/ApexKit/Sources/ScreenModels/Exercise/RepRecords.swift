import Core
import Foundation
import Training

/// An exercise's rep records, worked out from its sessions and never stored (exercise-detail-notes, "Rep records").
/// Judged as the live workout judges a PR (`PersonalRecord`; plan 2026-12-02-exercise-detail, rule 1): the record
/// for N reps is the heaviest weight of any set of N reps or more; a set belongs to the largest tracked count at or
/// under its reps; a count's record stands while nothing heavier was lifted for a higher count.
public nonisolated struct RepRecords: Equatable, Sendable {
    public struct Record: Equatable, Sendable {
        public let reps: Int
        public let pounds: Double
        /// Its set's weight typed in kilograms, if it was: shown as typed.
        let kilograms: Double?
        /// Pounds over the record it beat; nil for the first of its count ("First").
        public let gain: Double?
        public let day: Day
        public let workoutID: UUID
        /// Set within the 14 days up to today.
        public let isNew: Bool
        /// Still the record for its count: not beaten since, by its count or a higher one.
        public let isStanding: Bool
        /// Its weights are shown through it: the Weight setting.
        let measures: Measures
        /// The exercise's load: one added to the body is signed, "+55" (issue 375).
        let load: Exercise.Weight

        /// "1 rep", "8 reps".
        public var repsText: String { RepRecords.repsText(reps) }
        /// "345", "156.5", "+55": the weight without its unit.
        public var weightText: String { measures.load(pounds, typed: kilograms, as: load) }
        /// "lb", "kg".
        public var unit: String { measures.weightUnit }
        /// "+20" over the record it beat, or "First".
        public var gainText: String { PersonalRecord.gainText(gain, in: measures) }
        /// "Oct 15".
        public var dayText: String { day.monthAndDay }
    }

    /// Every record set, the newest first; on one day, the lower count first.
    public let history: [Record]

    /// The records that stand, by count: the card's rows.
    public var standing: [Record] { history.filter(\.isStanding).sorted { $0.reps < $1.reps } }

    /// The newest standing record: the Rep records page's top card.
    public var latest: Record? { history.first(where: \.isStanding) }

    /// A tracked count under the latest record on the Rep records page: its standing weight, nil with none ("–").
    public struct Count: Equatable, Sendable {
        public let reps: Int
        public let weight: String?

        /// "1 rep", "8 reps".
        public var repsText: String { RepRecords.repsText(reps) }
    }

    /// A year of History on the Rep records page.
    public struct Year: Equatable, Sendable {
        /// "2026".
        public let year: String
        /// The newest first.
        public let records: [Record]
    }

    /// "1 rep", "8 reps".
    public static func repsText(_ reps: Int) -> String { reps == 1 ? "1 rep" : "\(reps) reps" }

    /// Every count a record is kept for, the fewest reps first: the Rep records page's menu.
    public static var trackedCounts: [Int] { PersonalRecord.trackedReps.sorted() }

    /// Every tracked count but the latest record's, by count (turn 18a: "others centred under it").
    public var others: [Count] {
        Self.trackedCounts.filter { $0 != latest?.reps }.map { count in
            Count(reps: count, weight: standing.first { $0.reps == count }?.weightText)
        }
    }

    /// History by year, the newest first; with `reps`, only that count's records (the All reps menu).
    public func years(reps: Int?) -> [Year] {
        var years: [Year] = []
        for record in history where reps.map({ $0 == record.reps }) ?? true {
            let year = record.day.year
            if years.last?.year == year {
                years[years.count - 1] = Year(year: year, records: years[years.count - 1].records + [record])
            } else {
                years.append(Year(year: year, records: [record]))
            }
        }
        return years
    }

    /// A record as it was set, before what came after it is known.
    private struct Setting {
        let reps: Int
        let pounds: Double
        let kilograms: Double?
        let gain: Double?
        let session: ExerciseSession
    }

    /// The days a record stays New.
    private static let newDays = 14

    /// The records of `sessions`, the newest first as History reads them (two workouts on a day by their start), as
    /// of `today`; the weights shown through `measures`, signed for a load added to the body (`load`).
    package init(of sessions: [ExerciseSession], today: Day, measures: Measures, load: Exercise.Weight) {
        let counts = PersonalRecord.trackedReps.sorted()
        var best: [Int: Double] = [:]
        var set: [Setting] = []
        for session in sessions.reversed() {
            // Each count's heaviest set, the first on a tie: its pounds, and its kilograms as typed.
            var heaviest: [Int: SetValues] = [:]
            for values in session.sets {
                guard let pounds = values.pounds, let reps = values.reps, pounds > 0,
                    let count = counts.last(where: { $0 <= reps }), pounds > heaviest[count]?.pounds ?? 0
                else { continue }
                heaviest[count] = values
            }
            for (count, values) in heaviest.sorted(by: { $0.key < $1.key }) {
                let pounds = values.pounds ?? 0
                let prior = best.filter { $0.key >= count }.values.max()
                if let prior, pounds <= prior { continue }
                set.append(
                    Setting(
                        reps: count,
                        pounds: pounds,
                        kilograms: values.kilograms,
                        gain: prior.map { pounds - $0 },
                        session: session
                    ))
            }
            for (count, values) in heaviest { best[count] = max(best[count] ?? 0, values.pounds ?? 0) }
        }
        let records = set.enumerated().map { index, record in
            let beatenLater = set[(index + 1)...].contains { $0.reps >= record.reps && $0.pounds > record.pounds }
            let higher = best.filter { $0.key > record.reps }.values.max() ?? 0
            return Record(
                reps: record.reps,
                pounds: record.pounds,
                kilograms: record.kilograms,
                gain: record.gain,
                day: record.session.day,
                workoutID: record.session.workoutID,
                isNew: today.days(since: record.session.day) < Self.newDays,
                isStanding: !beatenLater && record.pounds > higher,
                measures: measures,
                load: load
            )
        }
        // Newest first, and on one day the lower count first, then the later workout's.
        history = records.indices.sorted { lhs, rhs in
            let (left, right) = (records[lhs], records[rhs])
            if left.day != right.day { return left.day > right.day }
            return left.reps != right.reps ? left.reps < right.reps : lhs > rhs
        }
        .map { records[$0] }
    }
}
