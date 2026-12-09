import Foundation

/// The backup as the app uses it (issue 224, Ben's pick B, 2026-12-08): the copies made by themselves, and Settings'
/// Backup row, the Backup page, a copy's page and Welcome back. `Backups` is the app's; a designed state draws a stand-in that reaches nothing.
public protocol BackupLibrary: AnyObject, Sendable {
    /// The last good copy, the last failure and the last restore.
    var status: BackupStatus { get }
    /// Whether a restore can be undone: the database it replaced is kept aside.
    var canUndoRestore: Bool { get }
    /// Makes a copy if `event` asks for one (`BackupSchedule`); a failure is kept in `status`, never thrown.
    func copy(on event: BackupSchedule.Event) async
    /// Every copy, newest first.
    func copies() async throws -> [BackupCopy]
    /// A copy now, whatever changed. Thrown as well as kept in `status`.
    func copyNow() async throws
    /// Puts `copy` back whole, the database it replaces kept aside; rings the storage bell after.
    func restore(_ copy: BackupCopy) async throws
    /// Puts back what the last restore replaced.
    func undoRestore() async throws
    /// What `copy` holds.
    func contents(of copy: BackupCopy) async throws -> BackupContents
    /// What the phone holds now.
    func contents() async throws -> BackupContents
}
