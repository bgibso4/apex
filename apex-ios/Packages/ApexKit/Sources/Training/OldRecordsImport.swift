import Foundation

/// Brings the old app's records over (segment 11): reads its database file once and writes its runs, workouts and
/// est. 1RMs into an empty database, in one transaction. The store implements it.
public protocol OldRecordsImport {
    /// Reads the old app's database at `file`, never changing it, and writes what fits into this database, every
    /// moment in `zone` (the old app kept none). Throws, writing nothing, when this database holds any row or the
    /// file is not the old app's.
    func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport

    /// Whether this database holds a record: a row in any table but the settings. The one rule for where the import
    /// is offered (Settings' Bring over old records) and for its refusal.
    func holdsRecords() throws -> Bool
}
