import Foundation
import Training

/// The real backup, but its look for the copies does not answer until it is let through: iCloud stalled (issue 428).
/// Everything else is the real engine's.
final class StalledBackups: BackupLibrary {
    private let backups: Backups
    private let gate: AsyncStream<Void>
    private let opening: AsyncStream<Void>.Continuation

    init(_ backups: Backups) {
        self.backups = backups
        (gate, opening) = AsyncStream.makeStream()
    }

    /// The look-up answers, now and from here on. Every test calls it before it ends, so no look-up outlives it.
    func letThrough() { opening.finish() }

    var status: BackupStatus { backups.status }
    var canUndoRestore: Bool { backups.canUndoRestore }
    func copy(on event: BackupSchedule.Event) async { await backups.copy(on: event) }

    func copies() async throws -> [BackupCopy] {
        for await _ in gate {}
        return try await backups.copies()
    }

    func copyNow() async throws { try await backups.copyNow() }
    func restore(_ copy: BackupCopy) async throws { try await backups.restore(copy) }
    func undoRestore() async throws { try await backups.undoRestore() }
    func contents(of copy: BackupCopy) async throws -> BackupContents { try await backups.contents(of: copy) }
    func contents() async throws -> BackupContents { try await backups.contents() }
}
