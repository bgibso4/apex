import Foundation

/// What the backup asks of the database (issue 224): a copy of the whole of it, and putting one back whole. The
/// database's gateway implements it (`Store+Backup.swift`); the backup never names it.
public protocol DatabaseCopies: Sendable {
    /// Writes a consistent copy of the whole database, as it is at one moment, to `file`, which must not exist yet.
    func copy(to file: URL) throws

    /// Replaces the whole database with the copy at `file`: never a merge, since a discarded or deleted workout
    /// leaves no trace a merge could go by. A copy a newer build made, or a file that is not a sound database, is
    /// refused and the database left as it was; an older copy is brought to this build's schema. Rings nothing:
    /// the caller tells the screens, on their own thread.
    func restore(from file: URL) throws
}
