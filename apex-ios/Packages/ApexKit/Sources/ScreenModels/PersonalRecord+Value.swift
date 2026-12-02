import Training

nonisolated extension PersonalRecord.Kind {
    /// "209 lb", an est. 1RM to the nearest pound; "45 lb" or "42.5 lb", a rep record's weight as entered.
    var value: String {
        switch self {
        case .estimatedMax(let pounds): "\(Int(pounds.rounded())) lb"
        case .reps(_, let pounds): "\(ExerciseCard.pounds(pounds)) lb"
        }
    }
}
