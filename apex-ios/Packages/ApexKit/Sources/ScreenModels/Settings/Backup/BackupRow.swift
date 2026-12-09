import Foundation
import Training

/// Settings' Backup row, under Data (Ben's pick B, 2026-12-08, B1): the last copy's time, or "Failed" with a dot
/// when the last try failed. "None yet" before the first copy.
public nonisolated struct BackupRow: Equatable, Sendable {
    public let value: String
    public let hasFailed: Bool

    init(_ status: BackupStatus, words: BackupWords) {
        hasFailed = status.hasFailed
        value = hasFailed ? "Failed" : status.lastCopy.map(words.moment) ?? "None yet"
    }
}
