import Foundation
import Testing
import Training

@testable import ScreenModels

/// The Backup screens (issue 224, Ben's pick B, 2026-12-08) over the real engine and the real store in memory, the
/// copies in a temporary folder: Settings' row, the Backup page's card and copies, a copy's page with its restore,
/// and Welcome back.
struct BackupScreensTests {
    /// Thursday 2026-08-20, 2:00 PM in GMT, the fixture's own moment: copies are "Today, 2:00 PM".
    private nonisolated static let moment = Date(timeIntervalSince1970: 1_787_234_400)
    private let fixture: LiveFixture
    private let root = FileManager.default.temporaryDirectory.appending(
        path: "apex-backup-screens-\(UUID().uuidString)")

    init() throws {
        fixture = try LiveFixture()
    }

    private func backups(folder: (@Sendable () throws -> URL)? = nil) -> Backups {
        let root = root
        return Backups(
            database: fixture.store,
            destination: FolderDestination(folder: folder ?? { root.appending(path: "folder") }),
            files: Backups.Files(
                keptAside: root.appending(path: "aside.sqlite"),
                status: root.appending(path: "status.json"),
                work: root.appending(path: "work")),
            bell: fixture.bell,
            now: { Self.moment },
            calendar: Calendar(identifier: .gregorian))
    }

    private func removeRoot() {
        // try? because a test that failed before it made the folder has nothing to remove.
        try? FileManager.default.removeItem(at: root)
    }

    /// Settings opened on an app with Pillars started and `backups`.
    private func settings(_ app: AppModel, _ backups: (any BackupLibrary)?) throws -> SettingsModel {
        app.backups = backups
        app.home.openSettings()
        guard case .settings(let settings) = app.home.path.last else { throw Unexpected() }
        return settings
    }

    /// The Backup page, opened from Settings' row.
    private func backupPage(_ app: AppModel, _ backups: Backups) async throws -> BackupModel {
        try settings(app, backups).openBackup()
        guard case .backup(let page) = app.home.path.last else { throw Unexpected() }
        await page.read()
        return page
    }

    private struct Unexpected: Error {}

    /// A folder that refuses, as iCloud does when it is full.
    private struct Full: Error, CustomStringConvertible {
        var description: String { "There is no room left in iCloud for the copy." }
    }

    // MARK: Settings' row

    @Test func withNoBackupTheRowIsLeftOut() throws {
        #expect(try settings(try fixture.app(), nil).backupRow == nil)
    }

    @Test func theRowSaysNoneYetThenTheLastCopysTime() async throws {
        defer { removeRoot() }
        let backups = backups()
        let settings = try settings(try fixture.app(), backups)
        #expect(settings.backupRow?.value == "None yet")

        try await backups.copyNow()
        await settings.appear()

        #expect(settings.backupRow?.value == "Today, 2:00 PM")
        #expect(settings.backupRow?.hasFailed == false)
    }

    @Test func theRowSaysFailedWhenTheLastTryFailed() async throws {
        defer { removeRoot() }
        let backups = backups(folder: { throw Full() })
        let settings = try settings(try fixture.app(), backups)

        await backups.copy(on: .workoutFinished)
        settings.storageChanged()

        #expect(settings.backupRow?.value == "Failed")
        #expect(settings.backupRow?.hasFailed == true)
    }

    // MARK: The Backup page

    @Test func theCardSaysNoCopyYetThenTheLastCopyAndTheCount() async throws {
        defer { removeRoot() }
        let page = try await backupPage(try fixture.app(), backups())
        #expect(page.card.title == "No copy yet")
        #expect(page.card.line == "iCloud Drive · 0 copies")

        await page.copyNow()

        #expect(
            page.card
                == BackupModel.Card(
                    heading: "Last copy",
                    title: "Today, 2:00 PM",
                    line: "iCloud Drive · 1 copy",
                    isFailure: false,
                    copyButton: "Make a copy now",
                    offersUndo: false
                ))
        #expect(page.copies?.map { $0.map(\.moment) } == .loaded(["Today, 2:00 PM"]))
    }

    @Test func aFailedCopyIsTheCardsLineAndTheButtonReadsTryAgain() async throws {
        defer { removeRoot() }
        let page = try await backupPage(try fixture.app(), backups(folder: { throw Full() }))

        await page.copyNow()

        #expect(page.card.line == "The copy at 2:00 PM failed: there is no room left in iCloud for the copy.")
        #expect(page.card.isFailure)
        #expect(page.card.copyButton == "Try again")
        #expect(page.failureTitle == "Could not make a copy")
        #expect(page.copies == .failed(StorageFailure(reason: "There is no room left in iCloud for the copy.")))
    }

    @Test func aFailureFromAnotherDayNamesTheDay() {
        let words = BackupWords(now: Self.moment, zone: .gmt)
        let failure = { (days: Double) in
            BackupModel.failureLine(
                .init(failedAt: Self.moment.addingTimeInterval(-days * 86_400), reason: "Full."), words: words)
        }
        #expect(failure(1) == "The copy yesterday at 2:00 PM failed: full.")
        #expect(failure(3) == "The copy on Mon, Aug 17 at 2:00 PM failed: full.")
    }

    @Test func aCopysRowPushesItsPage() async throws {
        defer { removeRoot() }
        let app = try fixture.app()
        let backups = backups()
        try await backups.copyNow()
        let page = try await backupPage(app, backups)

        let rows = try #require(page.copies?.loadedValue)
        page.open(try #require(rows.first))

        guard case .backupCopy(let copy) = app.home.path.last else { throw Unexpected() }
        #expect(copy.title == "Today, 2:00 PM")
    }

    // MARK: A copy's page

    @Test func theTableSetsThePhoneAgainstTheCopy() async throws {
        defer { removeRoot() }
        let app = try fixture.app()
        let backups = backups()
        try await backups.copyNow()
        try fixture.store.saveRun(LoggedRun(day: fixture.today.day, meters: 5000, seconds: 1500))
        let copy = try await copyPage(app, backups)

        await copy.read()

        #expect(
            copy.lines
                == .loaded([
                    .init(name: "Workouts", phone: "0", copy: "0"),
                    .init(name: "Runs", phone: "1", copy: "0"),
                    .init(name: "Programs", phone: "1", copy: "1"),
                    .init(name: "Latest workout", phone: "None", copy: "None"),
                ]))
        #expect(copy.lines?.loadedValue?.map(\.differs) == [false, true, false, false])
    }

    @Test func restoreAsksThenPutsTheCopyBackAndTheBackupPageSaysSoWithUndo() async throws {
        defer { removeRoot() }
        let app = try fixture.app()
        let backups = backups()
        try await backups.copyNow()
        try fixture.store.saveRun(LoggedRun(day: fixture.today.day, meters: 5000, seconds: 1500))
        let copy = try await copyPage(app, backups)

        copy.askRestore()
        #expect(copy.asksRestore)
        #expect(copy.restoreQuestion == "Restore the copy from today?")
        await copy.restore()

        guard case .backup(let page) = app.home.path.last else { throw Unexpected() }
        await page.read()
        #expect(try fixture.store.loggedRuns().isEmpty)
        #expect(
            page.card
                == BackupModel.Card(
                    heading: "Restored",
                    title: "The copy from today",
                    line: "At 2:00 PM. What was here before is kept.",
                    isFailure: false,
                    copyButton: "Make a copy now",
                    offersUndo: true
                ))
    }

    @Test func undoPutsBackWhatTheRestoreReplacedAndTheCardSaysTheLastCopyAgain() async throws {
        defer { removeRoot() }
        let app = try fixture.app()
        let backups = backups()
        try await backups.copyNow()
        try fixture.store.saveRun(LoggedRun(day: fixture.today.day, meters: 5000, seconds: 1500))
        let copy = try await copyPage(app, backups)
        await copy.restore()
        guard case .backup(let page) = app.home.path.last else { throw Unexpected() }

        page.askUndo()
        #expect(page.asksUndo)
        await page.undo()

        #expect(try fixture.store.loggedRuns().count == 1)
        #expect(page.card.heading == "Last copy")
        #expect(!page.card.offersUndo)
    }

    @Test func aRestoreOrAnUndoWhileAWorkoutIsOpenIsRefusedAndAsksNothing() async throws {
        defer { removeRoot() }
        let (app, _) = try fixture.started()
        let backups = backups()
        try await backups.copyNow()
        let copy = try await copyPage(app, backups)

        copy.askRestore()

        #expect(!copy.asksRestore)
        #expect(copy.failure == StorageFailure(reason: "Finish or discard the workout first."))
    }

    @Test func aCopyThatCannotBeReadSaysSoInTheTablesPlace() async throws {
        defer { removeRoot() }
        let app = try fixture.app()
        let backups = backups()
        try await backups.copyNow()
        let copy = try await copyPage(app, backups)
        try FileManager.default.removeItem(at: root.appending(path: "folder"))

        await copy.read()

        guard case .failed? = copy.lines else { throw Unexpected() }
    }

    private func copyPage(_ app: AppModel, _ backups: Backups) async throws -> BackupCopyModel {
        let page = try await backupPage(app, backups)
        let rows = try #require(page.copies?.loadedValue)
        page.open(try #require(rows.first))
        guard case .backupCopy(let copy) = app.home.path.last else { throw Unexpected() }
        return copy
    }

    // MARK: Welcome back

    @Test func anEmptyAppWithACopyIsWelcomedBackWithTheNewestCopy() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups

        await app.offerWelcomeBack()

        let welcome = try #require(app.welcome)
        #expect(welcome.moment == "Today, 2:00 PM")
        await welcome.read()
        #expect(welcome.detail.hasPrefix("0 workouts · 0 runs · "))
    }

    @Test func anAppHoldingARecordOrWithNoCopyIsNotWelcomedBack() async throws {
        defer { removeRoot() }
        let empty = fixture.appWithNoProgram()
        empty.backups = backups()
        await empty.offerWelcomeBack()
        #expect(empty.welcome == nil)

        try await backups().copyNow()
        let holding = try fixture.app()
        holding.backups = backups()
        await holding.offerWelcomeBack()
        #expect(holding.welcome == nil)
    }

    @Test func startFreshAndRestoreEachCloseWelcomeBack() async throws {
        defer { removeRoot() }
        try fixture.store.startRun(of: "pillars", on: fixture.today.day)
        let backups = backups()
        try await backups.copyNow()
        try fixture.store.eraseEverything()
        let app = fixture.appWithNoProgram()
        app.backups = backups

        await app.offerWelcomeBack()
        try #require(app.welcome).startFresh()
        #expect(app.welcome == nil)

        await app.offerWelcomeBack()
        await try #require(app.welcome).restore()
        #expect(app.welcome == nil)
        #expect(try fixture.store.holdsRecords())
    }

    /// Home shows while the copies are looked up: a program started then must never be replaced by Welcome back's
    /// Restore, which asks no dialog.
    @Test func welcomeBacksRestoreIsRefusedOnceAPEXHoldsARecord() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups
        await app.offerWelcomeBack()
        let welcome = try #require(app.welcome)

        try fixture.store.startRun(of: "pillars", on: fixture.today.day)
        await welcome.restore()

        #expect(welcome.failure?.reason == WelcomeBackModel.notEmpty)
        #expect(try fixture.store.holdsRecords())
        #expect(app.welcome != nil)
    }
}

extension Loaded {
    /// What was read; nil for a failure.
    fileprivate var loadedValue: Value? {
        if case .loaded(let value) = self { value } else { nil }
    }
}
