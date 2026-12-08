import Foundation
import Testing
import Training

/// A copy's file name says when it was made, in UTC, so the folder sorts by time and a name is never reused.
struct BackupCopyTests {
    private let made = Date(timeIntervalSince1970: 1_796_679_015.123)  // 2026-12-07 21:30:15.123 UTC

    @Test func aCopyIsNamedForTheMomentItWasMadeInUTC() {
        #expect(BackupCopy.name(at: made) == "apex-2026-12-07T21-30-15.123Z.sqlite")
    }

    @Test func aNameReadsBackAsItsMomentAndItsSize() throws {
        let copy = try #require(BackupCopy(name: "apex-2026-12-07T21-30-15.123Z.sqlite", bytes: 4096))
        #expect(copy.madeAt == made)
        #expect(copy.bytes == 4096)
    }

    @Test(arguments: [
        "apex-2026-12-07T21-30-15.123Z.sqlite.partial",
        "notes.txt",
        "apex-2026-13-07T21-30-15.123Z.sqlite",
        "apex-before-restore.sqlite",
        ".apex-2026-12-07T21-30-15.123Z.sqlite.icloud",
    ])
    func aFileNotNamedAsACopyIsNoCopy(name: String) {
        #expect(BackupCopy(name: name, bytes: 1) == nil)
    }
}
