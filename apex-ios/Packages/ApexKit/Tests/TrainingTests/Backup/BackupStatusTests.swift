import Foundation
import Testing

@testable import Training

/// How the backup last went: whether the last try failed, and a status saved before restores were kept.
struct BackupStatusTests {
    private let moment = Date(timeIntervalSince1970: 1_796_679_015)

    @Test func nothingTriedHasNotFailed() {
        #expect(!BackupStatus().hasFailed)
    }

    @Test func aFailureWithNoCopyOrAfterTheLastCopyHasFailed() {
        let failure = BackupStatus.Failure(failedAt: moment, reason: "full")
        #expect(BackupStatus(lastFailure: failure).hasFailed)
        #expect(BackupStatus(lastCopy: moment.addingTimeInterval(-60), lastFailure: failure).hasFailed)
    }

    @Test func aCopyAfterTheLastFailureHasNotFailed() {
        let failure = BackupStatus.Failure(failedAt: moment, reason: "full")
        #expect(!BackupStatus(lastCopy: moment.addingTimeInterval(60), lastFailure: failure).hasFailed)
    }

    @Test func aStatusSavedBeforeRestoresWereKeptReadsAsNoRestore() throws {
        let saved = Data(#"{"lastCopy":800000000}"#.utf8)
        let status = try JSONDecoder().decode(BackupStatus.self, from: saved)
        #expect(status == BackupStatus(lastCopy: Date(timeIntervalSinceReferenceDate: 800_000_000)))
    }
}
