import Core

/// Where the Weight and Distance settings are kept (README "Units"; settings-decisions 2b). Each switches the whole
/// app; storage holds pounds and meters whatever they say. Read only here: the Settings screen (follow-up 5 of the
/// 2026-12-02 export) adds the writes it makes; until then the launch flags and the tests write through `Store`.
public protocol UnitsStorage {
    /// The units Ben chose: the standard (lb, mi) for a setting never chosen.
    func units() throws -> Units
}
