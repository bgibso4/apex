import Foundation
import ScreenModels
import Testing
import Training

/// The app asks the backup for a copy when a workout is finished (issue 224, Ben, 2026-12-07: "i want this backup
/// to work automatically"), and a discard asks for none.
struct BackupWiringTests {
    private let fixture: LiveFixture
    private let root = FileManager.default.temporaryDirectory.appending(path: "apex-backup-wiring-\(UUID().uuidString)")

    init() throws {
        fixture = try LiveFixture()
    }

    private func copies() throws -> [BackupCopy] {
        try FolderDestination(folder: { [root] in root.appending(path: "folder") }).copies()
    }

    private func backups() -> Backups {
        Backups(
            database: fixture.store,
            destination: FolderDestination(folder: { [root] in root.appending(path: "folder") }),
            files: Backups.Files(
                keptAside: root.appending(path: "aside.sqlite"),
                status: root.appending(path: "status.json"),
                work: root.appending(path: "work")),
            bell: fixture.bell)
    }

    @Test func finishingAWorkoutMakesACopy() async throws {
        defer { removeRoot() }
        let (app, live) = try fixture.started()
        app.backups = backups()

        live.confirmFinish()
        await app.backingUp?.value

        #expect(try copies().count == 1)
    }

    @Test func discardingAWorkoutMakesNone() async throws {
        defer { removeRoot() }
        let (app, live) = try fixture.started()
        app.backups = backups()

        live.confirmDiscard()
        await app.backingUp?.value

        #expect(app.backingUp == nil)
    }

    private func removeRoot() {
        // try? because a test that failed before it made the folder has nothing to remove.
        try? FileManager.default.removeItem(at: root)
    }
}
