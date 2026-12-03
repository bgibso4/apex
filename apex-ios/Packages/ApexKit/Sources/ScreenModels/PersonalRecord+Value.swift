import Training

nonisolated extension PersonalRecord.Kind {
    /// "209 lb", an est. 1RM to the nearest pound (or kilogram); "45 lb" or "42.5 lb", a rep record's weight as
    /// entered (or in kilograms, "20.4 kg").
    func value(in measures: Measures) -> String {
        switch self {
        case .estimatedMax(let pounds): measures.wholeWeightWithUnit(pounds)
        case .reps(_, let pounds): measures.weightWithUnit(pounds)
        }
    }
}
