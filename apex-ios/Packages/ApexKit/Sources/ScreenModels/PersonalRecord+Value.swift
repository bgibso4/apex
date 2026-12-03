import Training

nonisolated extension PersonalRecord.Kind {
    /// "209 lb", an est. 1RM to the nearest pound; "45 lb" or "42.5 lb", a rep record's weight as entered.
    var value: String {
        switch self {
        case .estimatedMax(let pounds): "\(Int(pounds.rounded())) lb"
        case .reps(_, let pounds): "\(ExerciseCard.pounds(pounds)) lb"
        }
    }

    /// How much it beat `beaten` by, in the shown numbers: "+6" between est. 1RMs as written (209 over 203 lb), "+<1"
    /// for one up less than a pound (204.2 over 204.0, both 204 lb), "+2.5" between weights as entered.
    func gain(over beaten: Double) -> String {
        switch self {
        case .estimatedMax(let pounds):
            pounds.rounded() > beaten.rounded() ? PersonalRecord.gainText(pounds.rounded() - beaten.rounded()) : "+<1"
        case .reps(_, let pounds): PersonalRecord.gainText(pounds - beaten)
        }
    }
}

nonisolated extension PersonalRecord {
    /// "+20": pounds over the record beaten, without the unit; "First" for a first of its kind (Exercise detail's
    /// rep records, Workout complete's and Session detail's PRs).
    static func gainText(_ gain: Double?) -> String { gain.map { "+\(ExerciseCard.pounds($0))" } ?? "First" }
}
