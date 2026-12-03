import Core

/// Where the Weight and Distance settings are kept (README "Units"; settings-decisions 2b). Each switches the whole
/// app; storage holds pounds and meters whatever they say.
public protocol UnitsStorage {
    /// The units Ben chose: the standard (lb, mi) for a setting never chosen.
    func units() throws -> Units

    /// Keeps the Weight setting, changed in place. The Distance setting is left as it is.
    func setWeightUnit(_ unit: WeightUnit) throws

    /// Keeps the Distance setting, changed in place. The Weight setting is left as it is.
    func setDistanceUnit(_ unit: DistanceUnit) throws
}
