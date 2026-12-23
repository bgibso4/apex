import Training

/// The words the exercise tables write for what an exercise is (migrations `v14`, `v16`, `v29`), and back.
extension Store {
    /// An equipment or a muscle as the tables write it: its name in lowercase with hyphens (`smith-machine`).
    static func stored(_ word: some RawRepresentable<String>) -> String {
        word.rawValue.replacing(/[A-Z]/) { "-" + $0.output.lowercased() }
    }

    static func stored(_ countedBy: Exercise.CountedBy) -> String {
        switch countedBy {
        case .reps: "reps"
        case .time(clock: .hold): "time-hold"
        case .time(clock: .work): "time-work"
        case .time(clock: nil): "time-unclocked"
        case .distance: "distance"
        case .round: "round"
        }
    }

    static func stored(_ weight: Exercise.Weight) -> String {
        switch weight {
        case .none: "none"
        case .whole: "whole"
        case .added: "added"
        }
    }

    static func muscle(_ text: String) throws -> Muscle {
        try word(text, among: Muscle.allCases)
    }

    static func equipment(_ text: String) throws -> Equipment {
        try word(text, among: Equipment.allCases)
    }

    static func liftType(_ text: String) throws -> LiftType {
        guard let type = LiftType(rawValue: text) else { throw StoreError.notAnExerciseValue(text) }
        return type
    }

    static func countedBy(_ text: String) throws -> Exercise.CountedBy {
        let all: [Exercise.CountedBy] = [
            .reps, .time(clock: .hold), .time(clock: .work), .time(clock: nil), .distance, .round,
        ]
        guard let countedBy = all.first(where: { stored($0) == text }) else {
            throw StoreError.notAnExerciseValue(text)
        }
        return countedBy
    }

    static func weight(_ text: String) throws -> Exercise.Weight {
        guard let weight = [Exercise.Weight.none, .whole, .added].first(where: { stored($0) == text }) else {
            throw StoreError.notAnExerciseValue(text)
        }
        return weight
    }

    private static func word<Word: RawRepresentable<String>>(_ text: String, among words: [Word]) throws -> Word {
        guard let word = words.first(where: { stored($0) == text }) else { throw StoreError.notAnExerciseValue(text) }
        return word
    }
}
