import Core
import Foundation
import Training

/// One finished workout's sets of one exercise: a row of Exercise detail's Sessions (APEX README, "Exercise
/// session rows"; exercise turn 21a), and what its records and graph are worked out from. Logged sets only.
public nonisolated struct ExerciseSession: Equatable, Sendable, Identifiable {
    public let workoutID: UUID
    public let day: Day
    /// Its logged sets, in their order.
    let sets: [SetValues]
    let rpe: Int?
    /// The program's name.
    let program: String
    let isDeload: Bool
    /// The workout set a PR of the exercise (`WorkoutSummary.records`): the row's PR tag.
    public let hasRecord: Bool

    public var id: UUID { workoutID }

    package init(
        workoutID: UUID, day: Day, sets: [SetValues], rpe: Int?, program: String, isDeload: Bool, hasRecord: Bool
    ) {
        self.workoutID = workoutID
        self.day = day
        self.sets = sets
        self.rpe = rpe
        self.program = program
        self.isDeload = isDeload
        self.hasRecord = hasRecord
    }

    /// `exercise`'s sets in `entry`, History's workout. Nil when it logged none of them, or the workout has no id.
    init?(of exercise: Exercise.ID, in entry: HistoryEntry) {
        let logged = entry.record.sets.filter { $0.exerciseID == exercise && $0.isLogged }
            .sorted { $0.number < $1.number }
        guard let id = entry.record.id, !logged.isEmpty else { return nil }
        self.init(
            workoutID: id,
            day: entry.day,
            sets: logged.map(\.values),
            rpe: entry.record.ratings[exercise],
            program: entry.program.name,
            isDeload: entry.isDeload,
            hasRecord: entry.summary.records.contains { $0.exercise.id == exercise }
        )
    }

    /// Its best set's est. 1RM in pounds, unrounded (Epley, `PersonalRecord.estimatedMaxScore`). Nil with no set
    /// of weight and reps.
    var estimatedMax: Double? {
        let scores = sets.compactMap { set -> Double? in
            guard let pounds = set.pounds, let reps = set.reps, pounds > 0, reps > 0 else { return nil }
            return PersonalRecord.estimatedMaxScore(pounds: pounds, reps: reps)
        }
        return scores.max().map { $0 / 30 }
    }

    /// "4 × 8 · 270 lb" when every set is alike, else each set's reps, "8, 8, 8, 7 · 270 lb", so a missed rep is
    /// not hidden; weights that differ are a range, "270–285 lb"; sets of no weight are their reps alone.
    public var setsLine: String {
        let reps = sets.map { $0.reps.map(String.init) ?? "—" }
        let counted = Set(reps).count == 1 ? "\(sets.count) × \(reps[0])" : reps.joined(separator: ", ")
        let weights = sets.compactMap(\.pounds).filter { $0 > 0 }
        guard let lightest = weights.min(), let heaviest = weights.max() else { return counted }
        let sameWeight = lightest == heaviest && weights.count == sets.count
        let written =
            lightest == heaviest
            ? ExerciseCard.pounds(lightest) : "\(ExerciseCard.pounds(lightest))–\(ExerciseCard.pounds(heaviest))"
        return "\(sameWeight ? counted : reps.joined(separator: ", ")) · \(written) lb"
    }

    /// "RPE 8 · Pillars · Deload": an accessory's RPE is its number at the right, so its line is the program.
    public func meta(isMainLift: Bool) -> String {
        let rating = isMainLift ? rpe.map { "RPE \($0)" } : nil
        return [rating, program, isDeload ? "Deload" : nil].compactMap(\.self).joined(separator: " · ")
    }

    /// The number at the right: a main lift's est. 1RM, an accessory's RPE ("—" with none).
    public func number(isMainLift: Bool) -> String {
        let value = isMainLift ? estimatedMax.map { Int($0.rounded()) } : rpe
        return value.map(String.init) ?? "—"
    }

    /// "Tue": the date tile's top line.
    public var weekday: String { day.weekday.short }

    /// "10": the date tile's day.
    public var dayOfMonth: String { day.dayOfMonth }
}
