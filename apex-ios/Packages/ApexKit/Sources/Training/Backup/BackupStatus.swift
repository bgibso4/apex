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

    public var lastCopy: Date?
    public var lastFailure: Failure?

    public init(lastCopy: Date? = nil, lastFailure: Failure? = nil) {
        self.lastCopy = lastCopy
        self.lastFailure = lastFailure
    }
}
