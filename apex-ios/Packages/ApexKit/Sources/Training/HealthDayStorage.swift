import Core

/// Where the days a wearable measured are kept on the phone (Ben, 2026-12-09, `docs/decisions/2026-12-09-daily-health/`):
/// one day per source, so the Recovery card reads them offline. A wearable's account saves through it without
/// knowing the database, and the database knows nothing of the wearable. `Store` implements it
/// (`Store+HealthDays.swift`).
public protocol HealthDayStorage: Sendable {
    /// Saves `days` from `source` in one write: a day saved before is replaced in place, a day not among them is kept.
    func saveHealthDays(_ days: [HealthDay], from source: HealthSource) throws

    /// The days `source` has saved from `first` through `last`, oldest first.
    func healthDays(from source: HealthSource, between first: Day, and last: Day) throws -> [HealthDay]
}
