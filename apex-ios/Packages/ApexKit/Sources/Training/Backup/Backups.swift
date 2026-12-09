import Foundation
import OSLog
import Synchronization

/// The backup (issue 224, Ben's pick A, 2026-12-07): dated copies of the whole database in a folder (iCloud Drive's,
/// in the app), made by themselves (`BackupSchedule`), the oldest removed (`BackupKeeping`), and one put back whole
/// on request with the database it replaces kept aside, so the restore can be undone. It talks to the database
/// and the folder only through their protocols. Every attempt's outcome is kept in `status`, never only logged.
///
/// The work is synchronous file and database work, so the async calls run it off the caller's thread; one runs at
/// a time.
public final class Backups: BackupLibrary {
    private let database: any DatabaseCopies
    private let destination: any BackupDestination
    private let files: Files
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let bell: StorageBell
    private let schedule = Mutex(BackupSchedule())
    private let state: Mutex<BackupStatus>
    /// Held for a whole copy or restore, so two never run at once.
    private let working = Mutex(())
    private let logger = Logger(subsystem: "com.cadre.apex", category: "Backup")

    /// Where the backup keeps its own files on the phone.
    public struct Files: Sendable {
        /// The database a restore replaced, for its undo.
        public let keptAside: URL
        /// `status`, as JSON.
        public let status: URL
        /// Where a copy is written before it is moved into place, and a fetched copy is put.
        public let work: URL

        public init(keptAside: URL, status: URL, work: URL) {
            self.keptAside = keptAside
            self.status = status
            self.work = work
        }

        /// Beside the database at `database`: `apex-before-restore.sqlite` and `apex-backup.json` beside
        /// `apex.sqlite`; the work in a temporary folder of its own.
        public init(besideDatabase database: URL) {
            let name = database.deletingPathExtension().lastPathComponent
            let folder = database.deletingLastPathComponent()
            self.init(
                keptAside: folder.appending(path: "\(name)-before-restore.sqlite"),
                status: folder.appending(path: "\(name)-backup.json"),
                work: FileManager.default.temporaryDirectory.appending(
                    path: "\(name)-backup", directoryHint: .isDirectory))
        }
    }

    /// Listens to `bell`, so a write since the last copy makes one when the app goes to the background.
    public init(
        database: any DatabaseCopies,
        destination: any BackupDestination,
        files: Files,
        bell: StorageBell,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.database = database
        self.destination = destination
        self.files = files
        self.bell = bell
        self.now = now
        self.calendar = calendar
        state = Mutex(Self.read(files.status))
        bell.listen { [weak self] in self?.schedule.withLock { $0.changed() } }
    }

    /// The last good copy and the last failure.
    public var status: BackupStatus { state.withLock { $0 } }

    /// Whether a restore can be undone: the database it replaced is kept aside.
    public var canUndoRestore: Bool { FileManager.default.fileExists(atPath: files.keptAside.path) }

    /// Makes a copy if `event` asks for one (`BackupSchedule`). A failure is kept in `status` and logged, never
    /// thrown: nothing waits on an automatic copy.
    public func copy(on event: BackupSchedule.Event) async {
        guard let copy = schedule.withLock({ $0.copies(on: event) }) else { return }
        do {
            try await Self.offTheCallersThread { try self.makeCopy(covering: copy) }
        } catch {
            logger.error("The automatic copy failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// A copy now, whatever changed (the lab's Make a copy now). Thrown as well as kept in `status`.
    public func copyNow() async throws {
        let copy = schedule.withLock { $0.copy() }
        try await Self.offTheCallersThread { try self.makeCopy(covering: copy) }
    }

    /// Every copy in the folder, newest first.
    public func copies() async throws -> [BackupCopy] {
        try await Self.offTheCallersThread {
            try self.destination.copies().sorted { ($0.madeAt, $0.name) > ($1.madeAt, $1.name) }
        }
    }

    /// Puts `copy` back whole in place of the database, which is kept aside first, and rings the bell on the
    /// caller's thread, so the screens read again. A copy the database refuses (newer, damaged) changes nothing.
    public func restore(_ copy: BackupCopy) async throws {
        try await Self.offTheCallersThread {
            try self.working.withLock { _ in
                let fetched = try self.workFile()
                // try? because a work file left behind is only a temporary file: the system clears the folder.
                defer { try? FileManager.default.removeItem(at: fetched) }
                try self.destination.fetch(copy, to: fetched)
                try self.restore(from: fetched)
                self.record { $0.lastRestore = .init(copyMadeAt: copy.madeAt, restoredAt: self.now()) }
            }
        }
        bell.ring()
    }

    /// What `copy` holds: fetched to the phone (downloaded first if it is only in iCloud), checked and read. A copy
    /// a restore would refuse is refused here too.
    public func contents(of copy: BackupCopy) async throws -> BackupContents {
        try await Self.offTheCallersThread {
            try self.working.withLock { _ in
                let fetched = try self.workFile()
                // try? because a work file left behind is only a temporary file: the system clears the folder.
                defer { try? FileManager.default.removeItem(at: fetched) }
                try self.destination.fetch(copy, to: fetched)
                return try self.database.contents(ofCopyAt: fetched)
            }
        }
    }

    /// What the database holds now.
    public func contents() async throws -> BackupContents {
        try await Self.offTheCallersThread { try self.database.contents() }
    }

    /// Puts back the database the last restore replaced. The one it replaces is kept aside in turn, so an undo
    /// can itself be undone.
    public func undoRestore() async throws {
        try await Self.offTheCallersThread {
            try self.working.withLock { _ in
                guard self.canUndoRestore else { throw BackupFailure.nothingToUndo }
                // A file of its own, which the restore may migrate: the kept-aside one stays as it is until the
                // restore went through.
                let kept = try self.workFile()
                // try? because a work file left behind is only a temporary file: the system clears the folder.
                defer { try? FileManager.default.removeItem(at: kept) }
                try FileManager.default.copyItem(at: self.files.keptAside, to: kept)
                try self.restore(from: kept)
                self.record { $0.lastRestore = nil }
            }
        }
        bell.ring()
    }

    // MARK: The work

    /// A copy written to a work file and moved into the folder under its dated name; its outcome goes into
    /// `status`. Then the oldest are removed.
    private func makeCopy(covering copy: BackupSchedule.Copy) throws {
        try working.withLock { _ in
            let file = try workFile()
            // try? because a work file left behind is only a temporary file, and the move took it on success.
            defer { try? FileManager.default.removeItem(at: file) }
            do {
                try database.copy(to: file)
                // The system's time for the app ran out: the copy is never moved in, and its changes wait.
                try Task.checkCancellation()
                let madeAt = now()
                try destination.save(file, as: BackupCopy.name(at: madeAt))
                schedule.withLock { $0.copied(copy) }
                record { $0.lastCopy = madeAt }
            } catch let error as CancellationError {
                throw error
            } catch {
                record { $0.lastFailure = BackupStatus.Failure(failedAt: now(), reason: String(describing: error)) }
                throw error
            }
            removeOldest()
        }
    }

    /// Removing old copies is tidying, never the copy's outcome: a removal that fails is logged, and tried again
    /// after the next copy.
    private func removeOldest() {
        do {
            for copy in BackupKeeping.removed(from: try destination.copies(), now: now(), calendar: calendar) {
                try Task.checkCancellation()
                try destination.remove(copy)
            }
        } catch {
            logger.error("Old copies were not removed: \(String(describing: error), privacy: .public)")
        }
    }

    /// The database copied aside first, then replaced by `file` (a work file, which the restore may migrate). The
    /// copy takes the kept-aside file's place only once the restore went through, so a refused restore keeps the
    /// last one's undo. Once the database has changed the copy is never deleted: if it cannot take that place, it
    /// stays in the work folder.
    private func restore(from file: URL) throws {
        let current = try workFile()
        try database.copy(to: current)
        do {
            try database.restore(from: file)
        } catch {
            // try? because the database did not change: the copy of it is only a temporary file.
            try? FileManager.default.removeItem(at: current)
            throw error
        }
        if FileManager.default.fileExists(atPath: files.keptAside.path) {
            _ = try FileManager.default.replaceItemAt(files.keptAside, withItemAt: current)
        } else {
            try FileManager.default.moveItem(at: current, to: files.keptAside)
        }
    }

    /// A work file's place, which does not exist yet.
    private func workFile() throws -> URL {
        try FileManager.default.createDirectory(at: files.work, withIntermediateDirectories: true)
        return files.work.appending(path: "\(UUID().uuidString).sqlite")
    }

    private func record(_ change: (inout BackupStatus) -> Void) {
        let status = state.withLock { status in
            change(&status)
            return status
        }
        do {
            try JSONEncoder().encode(status).write(to: files.status, options: .atomic)
        } catch {
            logger.error("The backup's status was not saved: \(String(describing: error), privacy: .public)")
        }
    }

    /// The status a file holds; none for a file missing or unreadable (said in the log).
    private static func read(_ file: URL) -> BackupStatus {
        guard FileManager.default.fileExists(atPath: file.path) else { return BackupStatus() }
        do {
            return try JSONDecoder().decode(BackupStatus.self, from: Data(contentsOf: file))
        } catch {
            Logger(subsystem: "com.cadre.apex", category: "Backup").error(
                "The backup's status could not be read: \(String(describing: error), privacy: .public)")
            return BackupStatus()
        }
    }

    @concurrent private static func offTheCallersThread<Result: Sendable>(
        _ work: @Sendable () throws -> Result
    ) async throws -> Result {
        try work()
    }
}
