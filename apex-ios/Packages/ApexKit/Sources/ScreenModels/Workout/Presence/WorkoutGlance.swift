import Foundation
import Training

/// What the lock-screen card and the rest-over banner say about the workout in progress, decided when the app last
/// ran: the phone draws it while the app sleeps, so it holds moments, never "now" (issue 153; decision 1 of
/// docs/specs/2026-11-30-live-workout-decisions.md). The card is about the exercise he is in, not the whole
/// workout (Ben, 2026-12-01).
public nonisolated struct WorkoutGlance: Codable, Hashable, Sendable {
    /// A set's dot on the card: done, the next (blue), or to come.
    public enum Dot: String, Codable, Hashable, Sendable {
        case done, next, toCome
    }

    /// The exercise he is in and its next set.
    public struct Current: Codable, Hashable, Sendable {
        /// The exercise's id: what the card's Log set names, with `set`, so a tap on a card drawn before the set was
        /// logged in the app logs nothing.
        public let exerciseID: String
        public let name: String
        /// The next set's number, and how many sets the exercise has.
        public let set: Int
        public let sets: Int
        /// "245 lb × 8", "1:00", "8 reps", "250 m".
        public let words: String
        /// The big number between sets: the weight, "245", or the set's words when it has none.
        public let big: String
        public let dots: [Dot]
        /// The card's Log set, "Log set 3 · 245 × 8": it logs the next set as planned and starts its rest (issue
        /// 153, 1b option D, layout "5+"). Nil when that set is not a plain tick in the app: a timed set, which runs
        /// on the app's clock; a round of a circuit, picked on the day; a set the app opens the editor for.
        public let logButton: String?

        package init(
            exerciseID: String,
            name: String,
            set: Int,
            sets: Int,
            words: String,
            big: String,
            dots: [Dot],
            logButton: String?
        ) {
            self.exerciseID = exerciseID
            self.name = name
            self.set = set
            self.sets = sets
            self.words = words
            self.big = big
            self.dots = dots
            self.logButton = logButton
        }
    }

    /// "Upper Strength · Heavy Pull".
    public let session: String
    /// The workout's clock counts up from here.
    public let startedAt: Date
    /// Nil once every set is logged.
    public let exercise: Current?
    /// The end of the rest the set logged last starts, run out or not. Nil when none: skipped, or no set logged.
    public let restEndsAt: Date?

    package init(session: String, startedAt: Date, exercise: Current?, restEndsAt: Date?) {
        self.session = session
        self.startedAt = startedAt
        self.exercise = exercise
        self.restEndsAt = restEndsAt
    }

    /// The card's face once the phone says whether the rest has run out (the card's stale date).
    public func face(restIsOver: Bool) -> CardFace {
        guard let exercise else { return .allLogged }
        guard let restEndsAt else { return .set(label: "Set \(exercise.set) of \(exercise.sets)", big: exercise.big) }
        return restIsOver ? .restOver(since: restEndsAt) : .resting(until: restEndsAt)
    }

    /// The card's face at `moment`: what a picture draws.
    public func face(at moment: Date) -> CardFace {
        face(restIsOver: restEndsAt.map { $0 <= moment } ?? false)
    }
}

extension WorkoutGlance {
    /// The glance of a workout: the exercise he is in is the one whose timed set runs; else the one of the set logged
    /// last while it has a set left (in a superset, the member that opens next); else the first not finished, the
    /// one the screen opens on. Its weight through `measures`, the Weight setting.
    init(session: Program.Session, record: WorkoutRecord, workout: LiveWorkout, measures: Measures) {
        let inHand = workout.lastLogged.flatMap { set in workout.exercises.first { $0.exercise.id == set.exerciseID } }
        let id: Exercise.ID? =
            if let running = workout.running {
                running.exerciseID
            } else if let inHand, let place = inHand.superset {
                workout.openMember(ofSuperset: place) ?? workout.firstUnfinished
            } else if let inHand, !inHand.isFinished {
                inHand.exercise.id
            } else {
                workout.firstUnfinished
            }
        let entry = id.flatMap { id in workout.exercises.first { $0.exercise.id == id } }
        self.init(
            session: session.name,
            startedAt: record.startedAt,
            exercise: entry.flatMap { Self.current($0, in: workout, measures) },
            restEndsAt: workout.latestRest?.endsAt
        )
    }

    private static func current(_ entry: LiveWorkout.Entry, in workout: LiveWorkout, _ measures: Measures) -> Current? {
        guard let next = entry.nextSet, let row = entry.rows.first(where: { $0.number == next }) else { return nil }
        let values = row.values
        let amount = amountWords(values, alone: !entry.exercise.takesWeight || values.pounds == nil)
        let weight = entry.exercise.takesWeight ? measures.weight(of: values) : nil
        let words = weight.map { "\($0) \(measures.weightUnit) × \(amount)" } ?? amount
        let isTick = (entry.takesReps || entry.takesMeters) && workout.canLog(entry.exercise.id, next)
        return Current(
            exerciseID: entry.exercise.id,
            name: entry.exercise.name,
            set: next,
            sets: entry.rows.count,
            words: words,
            big: weight ?? amount,
            dots: entry.rows.map { $0.isLogged ? .done : $0.number == next ? .next : .toCome },
            // The page's words: the weight without its unit, "245 × 8"; alone, the card's own, "8 reps".
            logButton: isTick ? "Log set \(next) · \(weight.map { "\($0) × \(amount)" } ?? amount)" : nil
        )
    }

    /// "8", "1:00", "60 m" after a weight; "8 reps", "1:00", "250 m" alone; "Round" for a round of a circuit.
    private static func amountWords(_ values: SetValues, alone: Bool) -> String {
        if let meters = values.meters { return "\(meters) m" }
        if let reps = values.reps, alone { return "\(reps) reps" }
        let value = ExerciseCard.value(values)
        return value.isEmpty ? "Round" : value
    }
}
