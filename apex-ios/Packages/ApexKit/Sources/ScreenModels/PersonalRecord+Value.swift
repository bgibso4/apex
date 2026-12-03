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

    /// How much it beat `beaten` by, in the shown numbers: between est. 1RMs as written, "+6" (209 over 203 lb) or
    /// "+<1" when both are written the same (204.2 over 204.0 lb); between weights as entered, "+2.5".
    func gain(over beaten: Double, in measures: Measures) -> String {
        switch self {
        case .estimatedMax(let pounds): measures.wholeGain(pounds, over: beaten)
        case .reps(_, let pounds): measures.gain(pounds - beaten)
        }
    }
}

nonisolated extension PersonalRecord {
    /// "+20", "+9.1": pounds over the record beaten, in `measures`' unit and without it; "First" for a first of its
    /// kind (Exercise detail's rep records).
    static func gainText(_ gain: Double?, in measures: Measures) -> String { gain.map(measures.gain) ?? "First" }
}
