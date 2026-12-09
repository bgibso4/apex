import Foundation

/// How the backup last went, so it is never silent when it fails (issue 224): when the last good copy was made,
/// and the last failure with its reason. Kept in a file of its own beside the database, never in it, so a restore
/// never puts back an old status.
public nonisolated struct BackupStatus: Codable, Equatable, Sendable {
    public struct Failure: Codable, Equatable, Sendable {
        public let failedAt: Date
        public let reason: String

        public init(failedAt: Date, reason: String) {
            self.failedAt = failedAt
            self.reason = reason
        }
    }

    /// The last restore that went through: which copy, by when it was made, and when it was put back. Taken out
    /// by Undo restore. The Backup page shows it, with Undo, while it is here (Ben's pick B, 2026-12-08).
    public struct Restore: Codable, Equatable, Sendable {
        public let copyMadeAt: Date
        public let restoredAt: Date

        public init(copyMadeAt: Date, restoredAt: Date) {
            self.copyMadeAt = copyMadeAt
            self.restoredAt = restoredAt
        }
    }

    public var lastCopy: Date?
    public var lastFailure: Failure?
    /// Missing from a status saved before restores were kept: read as none.
    public var lastRestore: Restore?

    public init(lastCopy: Date? = nil, lastFailure: Failure? = nil, lastRestore: Restore? = nil) {
        self.lastCopy = lastCopy
        self.lastFailure = lastFailure
        self.lastRestore = lastRestore
    }

    /// Whether the last try failed: a failure after the last good copy, or with none.
    public var hasFailed: Bool {
        guard let lastFailure else { return false }
        return lastCopy.map { lastFailure.failedAt > $0 } ?? true
    }
}
