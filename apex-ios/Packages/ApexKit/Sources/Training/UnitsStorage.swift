import Core

/// Where the Weight and Distance settings are kept (README "Units"; settings-decisions 2b). Each switches the whole
/// app; storage holds pounds and meters whatever they say. Settings writes them.
public protocol UnitsStorage {
    /// The units Ben chose: the standard (lb, mi) for a setting never chosen.
    func units() throws -> Units
    /// Stores Weight, and only it.
    func setWeightUnit(_ unit: WeightUnit) throws
    /// Stores Distance, and only it.
    func setDistanceUnit(_ unit: DistanceUnit) throws
}
