import Training

/// The progression prompt's line under an exercise's RPE row, as words (APEX README, "Workout session,
/// progression prompt", "when the progression prompt shows"; the live demo's prompt and its line after ✓ or ✕).
public nonisolated enum ProgressionLine: Equatable, Sendable {
    /// "Felt easy. Go to" "170 lb" (or "77.1 kg", or a time, "1:00") "?", with ✓ and ✕; Up's in moss, Down's
    /// white (nothing in Down is moss).
    case asking(words: String, amount: String, isUp: Bool)
    /// "↑ Next session · 170 lb" in moss once Up is taken; "↓ Next session · 160 lb" and, after ✕, "Next session ·
    /// 165 lb" (the weight kept) in grey. Undo at its right.
    case answered(words: String, isMoss: Bool)

    /// The entry's line, its weights through `measures`, a time as the live clock writes it: none when nothing
    /// is offered.
    init?(_ entry: LiveWorkout.Entry, measures: Measures) {
        guard let offer = entry.offer else { return nil }
        let isUp = offer.direction == .stepUp
        let offered = Self.text(offer.target, measures)
        guard let answer = entry.answer else {
            self = .asking(words: isUp ? "Felt easy. Go to" : "Felt hard twice. Drop to", amount: offered, isUp: isUp)
            return
        }
        guard answer.taken else {
            // ✕ keeps today's weight or time: the heaviest or longest set, which the offer stepped from.
            let kept = offer.steppedFrom(by: entry.exercise.progressionStep)
            self = .answered(words: "Next session · \(Self.text(kept, measures))", isMoss: false)
            return
        }
        self = .answered(words: "\(isUp ? "↑" : "↓") Next session · \(offered)", isMoss: isUp)
    }

    /// A weight through `measures`; a time is no unit, so "1:00" as the live clock writes it.
    private static func text(_ target: Progression.Target, _ measures: Measures) -> String {
        switch target {
        case .pounds(let pounds): measures.weightWithUnit(pounds)
        case .seconds(let seconds): LiveWorkoutModel.clock(Double(seconds))
        }
    }
}
