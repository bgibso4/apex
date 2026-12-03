import Core

/// Where the Weight and Distance settings are kept (README "Units"; settings-decisions 2b). Each switches the whole
/// app; storage holds pounds and meters whatever they say.
public protocol UnitsStorage {
    /// The units Ben chose: the standard (lb, mi) for a setting never chosen.
    func units() throws -> Units

    /// Keeps both settings, each changed in place.
    func setUnits(_ units: Units) throws
}
