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
    /// Its weights are shown through it: the Weight setting.
    let measures: Measures

    public var id: UUID { workoutID }

    package init(
        workoutID: UUID,
        day: Day,
        sets: [SetValues],
        rpe: Int?,
        program: String,
        isDeload: Bool,
        hasRecord: Bool,
        measures: Measures
    ) {
        self.workoutID = workoutID
        self.day = day
        self.sets = sets
        self.rpe = rpe
        self.program = program
        self.isDeload = isDeload
        self.hasRecord = hasRecord
        self.measures = measures
    }

    /// `exercise`'s sets in `entry`, History's workout. Nil when it logged none of them, or the workout has no id.
    init?(of exercise: Exercise.ID, in entry: HistoryEntry, measures: Measures) {
        let logged = entry.record.sets.filter { $0.exerciseID == exercise && $0.isLogged }
            .sorted { $0.number < $1.number }
        guard let id = entry.record.id, !logged.isEmpty else { return nil }
        self.init(
            workoutID: id,
            day: entry.day,
            sets: logged.map(\.values),
            rpe: entry.record.ratings[exercise],
            program: entry.ofRun?.program.name ?? WithoutProgram.line,
            isDeload: entry.isDeload,
            hasRecord: entry.summary.records.contains { $0.exercise.id == exercise },
            measures: measures
        )
    }

    /// Its est. 1RM in pounds, unrounded: `LiftSessions`', so a row says what Progress says. Nil with no set of
    /// weight and reps.
    var estimatedMax: Double? { LiftSessions.estimatedMax(ofSets: sets) }

    /// "335 × 3", "152 × 3" in kilograms: the set its est. 1RM comes from, the first of the best on a tie; the est. 1RM
    /// graph's readout. Nil with no set of weight and reps.
    var topSet: String? {
        LiftSessions.topSet(of: sets).map { "\(measures.weight($0.pounds)) × \($0.reps)" }
    }

    /// "4 × 8 · 270 lb" (or "122.5 kg") when every set is alike, else each set's reps, "8, 8, 8, 7 · 270 lb", so a
    /// missed rep is not hidden; weights that differ are a range, "270–285 lb". A set of no weight is no other weight,
    /// so it splits nothing; sets of no weight at all are their reps alone, "3 × 12". A set of no reps has none to
    /// write: with none of reps, the sets are counted, "3 sets · 270 lb".
    public var setsLine: String {
        let weights = sets.compactMap(\.pounds).filter { $0 > 0 }
        let lightest = weights.min()
        let heaviest = weights.max()
        let counted = repsLine(alike: lightest == heaviest)
        guard let lightest, let heaviest else { return counted }
        let written =
            lightest == heaviest
            ? measures.weight(lightest) : "\(measures.weight(lightest))–\(measures.weight(heaviest))"
        return "\(counted) · \(written) \(measures.weightUnit)"
    }

    /// "3 × 12" when every set is alike, else each set's reps, "12, 12, 11"; with none of reps the sets counted,
    /// "3 sets". `alike` is false when the weights differ, which makes alike reps each set's too. The sets line's
    /// first part, and the Weight graph's readout's.
    func repsLine(alike: Bool = true) -> String {
        let reps = sets.compactMap(\.reps)
        if reps.isEmpty { return sets.count == 1 ? "1 set" : "\(sets.count) sets" }
        if Set(reps).count == 1 && alike { return "\(reps.count) × \(reps[0])" }
        return reps.map(String.init).joined(separator: ", ")
    }

    /// The weight used: its heaviest set's, in pounds. Nil with no set of a weight.
    var weight: Double? { sets.compactMap(\.pounds).filter { $0 > 0 }.max() }

    /// Its sets' reps, those of no reps left out.
    var reps: [Int] { sets.compactMap(\.reps) }

    /// Its RPE as a readout writes it, "RPE 8". Nil with none.
    var rpeText: String? { rpe.map { "RPE \($0)" } }

    /// "RPE 8 · Pillars · Deload": an accessory's RPE is its number at the right, so its line is the program.
    public func meta(isMainLift: Bool) -> String {
        let rating = isMainLift ? rpeText : nil
        return [rating, program, isDeload ? "Deload" : nil].compactMap(\.self).joined(separator: " · ")
    }

    /// The number at the right: a main lift's est. 1RM to the whole pound or kilogram, an accessory's RPE (the
    /// no-value mark with none).
    public func number(isMainLift: Bool) -> String {
        let value = isMainLift ? estimatedMax.map(measures.wholeWeight) : rpe.map(String.init)
        return value ?? TrainingTile.none
    }

    /// "Tue": the date tile's top line.
    public var weekday: String { day.weekday.short }

    /// "10": the date tile's day.
    public var dayOfMonth: String { day.dayOfMonth }
}
