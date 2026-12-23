import Core
import Training

/// The Program summary's Personal records (summary-decisions, PRs and "PRs: see all", turns 4 and 5 and after turn
/// 10): every est. 1RM the run raised, always shown, then the rep records (1, 3, 5, 8, 12, 15 reps), three shown and
/// the rest behind "Show N more". Its PRs are History's (`WorkoutSummary.records`), never judged again.
public nonisolated struct RunRecords: Equatable, Sendable {
    /// A lift whose est. 1RM rose in the run: "Back Squat", "342 lb", "+28".
    public struct EstimatedMax: Equatable, Sendable, Identifiable {
        /// The lift, whose Exercise detail the row opens.
        public let exercise: Exercise
        public let value: String
        public let rise: String
        /// The est. 1RM in pounds: what the Program review words through `Measures`.
        public let pounds: Double

        public var name: String { exercise.name }
        public var id: String { name }

        package init(exercise: Exercise, value: String, rise: String, pounds: Double) {
            self.exercise = exercise
            self.value = value
            self.rise = rise
            self.pounds = pounds
        }
    }

    /// The latest record of a lift for a rep count: "Back Squat", "5 reps · ", "285", "Oct 2".
    public struct RepRecord: Equatable, Sendable, Identifiable {
        /// The lift, whose Exercise detail the row opens.
        public let exercise: Exercise
        /// The count, in grey, before the weight.
        public let reps: String
        /// As logged, in the Weight setting (`Measures.weight`), in the text's ink.
        public let weight: String
        /// The day it was set.
        public let day: String
        /// The rep count: what the Program review words ("5 reps").
        public let count: Int

        public var name: String { exercise.name }
        public var id: String { name + reps }
    }

    /// Every lift whose est. 1RM rose, the largest rise first.
    public let estimatedMaxes: [EstimatedMax]
    /// The latest per lift and rep count, newest first.
    public let repRecords: [RepRecord]

    /// The rep records shown at first (turn 5).
    private static let shownAtFirst = 3

    /// The section's rows: what its label and the top card's PRs say.
    public var count: Int { estimatedMaxes.count + repRecords.count }
    public var isEmpty: Bool { estimatedMaxes.isEmpty && repRecords.isEmpty }

    /// The rep records shown: three, or every one once open.
    public func shownRepRecords(expanded: Bool) -> [RepRecord] {
        expanded ? repRecords : Array(repRecords.prefix(Self.shownAtFirst))
    }

    /// "Show 2 more", "Show fewer" once open; nil with three or fewer.
    public func toggle(expanded: Bool) -> String? {
        guard repRecords.count > Self.shownAtFirst else { return nil }
        return expanded ? "Show fewer" : "Show \(repRecords.count - Self.shownAtFirst) more"
    }

    /// The records of `workouts`, a run's, oldest first, with `earlier` every workout before the run's first, of any
    /// run: what a rise is measured from (NEEDS BEN 4). A lift with no earlier history rises from its first workout
    /// in the run. Weights through `measures`; a rise is of the whole pounds or kilograms shown, "+<1" when both are
    /// written the same (`Measures.wholeGain`, as the Program review words it).
    init(of workouts: [HistoryEntry], earlier: [HistoryEntry], measures: Measures) {
        let records = Self.records(of: workouts)
        let raised = records.filter { $0.reps == nil }
        let rises = raised.compactMap { record -> (EstimatedMax, Int)? in
            let lift = record.exercise.id
            // Sets with no weight are no est. 1RM: the first history with one, before the run, else in it.
            let first = workouts.lazy.compactMap { LiftHistory.of(Self.sets(of: lift, in: [$0])) }.first
            guard let start = (LiftHistory.of(Self.sets(of: lift, in: earlier)) ?? first)?.estimatedMax else {
                return nil
            }
            // The sort's key: the rise in the whole units shown.
            let rise = Int(measures.weightValue(record.pounds).rounded()) - Int(measures.weightValue(start).rounded())
            let max = EstimatedMax(
                exercise: record.exercise,
                value: measures.wholeLoadWithUnit(record.pounds, as: record.exercise.weight),
                rise: measures.wholeGain(record.pounds, over: start),
                pounds: record.pounds)
            return (max, rise)
        }
        estimatedMaxes = rises.enumerated()
            .sorted { $0.element.1 != $1.element.1 ? $0.element.1 > $1.element.1 : $0.offset < $1.offset }
            .map(\.element.0)
        // Newest workout first; within one, the session's order.
        repRecords = records.enumerated()
            .sorted {
                $0.element.workout != $1.element.workout
                    ? $0.element.workout > $1.element.workout : $0.offset < $1.offset
            }
            .map(\.element)
            .compactMap { record in
                record.reps.map { count in
                    RepRecord(
                        exercise: record.exercise,
                        reps: count == 1 ? "1 rep · " : "\(count) reps · ",
                        weight: measures.load(record.pounds, typed: record.kilograms, as: record.exercise.weight),
                        day: record.day.monthAndDay,
                        count: count
                    )
                }
            }
    }

    /// How many rows the records of `workouts` make: Home's celebration card's PRs, which the summary's top card
    /// repeats.
    static func count(of workouts: [HistoryEntry]) -> Int {
        records(of: workouts).count
    }

    /// A PR of the run, the latest of its lift and kind.
    private struct Latest {
        let exercise: Exercise
        /// Nil for an est. 1RM.
        let reps: Int?
        let pounds: Double
        /// A rep record's weight typed in kilograms, if it was.
        let kilograms: Double?
        let day: Day
        /// Its workout's place in the run, oldest first.
        let workout: Int
    }

    /// The latest record of each lift and kind (an est. 1RM, or a rep count), in the order each was last set.
    private static func records(of workouts: [HistoryEntry]) -> [Latest] {
        var latest: [Latest] = []
        for (index, entry) in workouts.sorted(by: { $0.record.startedAt < $1.record.startedAt }).enumerated() {
            for record in entry.summary.records {
                let found: Latest
                switch record.kind {
                case .estimatedMax(let pounds):
                    found = Latest(
                        exercise: record.exercise,
                        reps: nil,
                        pounds: pounds,
                        kilograms: nil,
                        day: entry.day,
                        workout: index
                    )
                case .reps(let count, let pounds, let kilograms):
                    found = Latest(
                        exercise: record.exercise,
                        reps: count,
                        pounds: pounds,
                        kilograms: kilograms,
                        day: entry.day,
                        workout: index
                    )
                }
                latest.removeAll { $0.exercise.id == found.exercise.id && $0.reps == found.reps }
                latest.append(found)
            }
        }
        return latest
    }

    private static func sets(of lift: Exercise.ID, in workouts: [HistoryEntry]) -> [LoggedSet] {
        workouts.flatMap { $0.record.sets.filter { $0.exerciseID == lift } }
    }
}
