import Training

/// The progression prompt's line under an exercise's RPE row, as words (APEX README, "Workout session,
/// progression prompt", "when the progression prompt shows"; the live demo's prompt and its line after ✓ or ✕).
public nonisolated enum ProgressionLine: Equatable, Sendable {
    /// "Felt easy. Go to" "170 lb" (or "77.1 kg") "?", with ✓ and ✕; Up's weight in moss, Down's white (nothing in Down is moss).
    case asking(words: String, weight: String, isUp: Bool)
    /// "↑ Next session · 170 lb" in moss once Up is taken; "↓ Next session · 160 lb" and, after ✕, "Next session ·
    /// 165 lb" (the weight kept) in grey. Undo at its right.
    case answered(words: String, isMoss: Bool)

    /// The entry's line, its weights through `measures`: none when nothing is offered.
    init?(_ entry: LiveWorkout.Entry, measures: Measures) {
        guard let offer = entry.offer else { return nil }
        let isUp = offer.direction == .stepUp
        let offered = measures.weightWithUnit(offer.pounds)
        guard let answer = entry.answer else {
            self = .asking(words: isUp ? "Felt easy. Go to" : "Felt hard twice. Drop to", weight: offered, isUp: isUp)
            return
        }
        guard answer.taken else {
            // ✕ keeps today's weight: the heaviest set, which the offer stepped from.
            let kept = offer.steppedFrom(by: entry.exercise.progressionStep)
            self = .answered(words: "Next session · \(measures.weightWithUnit(kept))", isMoss: false)
            return
        }
        self = .answered(words: "\(isUp ? "↑" : "↓") Next session · \(offered)", isMoss: isUp)
    }
}
