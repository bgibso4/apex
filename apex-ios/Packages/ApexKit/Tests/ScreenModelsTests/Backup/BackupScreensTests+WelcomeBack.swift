import Foundation
import Testing
import Training

@testable import ScreenModels

/// Welcome back (Ben's pick B5), over the same engine and store as the rest of `BackupScreensTests`: offered at
/// launch while APEX holds no record and a copy exists, with no flash of Home before it (issue 428).
extension BackupScreensTests {
    /// Welcome back offered at launch, and its look-up done.
    private func offer(_ app: AppModel) async {
        app.offerWelcomeBack()
        await app.lookingForCopy?.value
    }

    /// The defect of issue 428 (item 4): Home showed while the copies were looked up. An empty app shows neither
    /// Home nor Welcome back until the look-up has answered, then Welcome back.
    @Test func anEmptyAppShowsNoHomeWhileItLooksForACopy() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups

        // The look-up runs on the main actor, so it cannot answer before this test's next suspension.
        app.offerWelcomeBack()
        #expect(app.lookingForCopy != nil)
        #expect(app.welcome == nil)

        await app.lookingForCopy?.value
        #expect(app.lookingForCopy == nil)
        #expect(app.welcome != nil)
    }

    /// A stalled iCloud never leaves the launch blank (issue 428): past the limit the ground lifts onto Home. The
    /// limit is zero here, so the test does not wait; the time limit makes a wait that never ends fail, not hang.
    @Test(.timeLimit(.minutes(1))) func aLookUpThatNeverAnswersGivesWayToHome() async throws {
        defer { removeRoot() }
        let backups = StalledBackups(backups())
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups

        app.offerWelcomeBack(waitingAtMost: .zero)
        #expect(app.lookingForCopy != nil)
        await app.lookingForCopy?.value

        #expect(app.lookingForCopy == nil)
        #expect(app.welcome == nil)
        // The look-up ends before the folder is removed.
        backups.letThrough()
        await app.copyLookUp?.value
    }

    /// A copy found after Home showed is not put over Home: Settings › Backup offers it.
    @Test(.timeLimit(.minutes(1))) func aCopyFoundAfterTheLimitIsNotOfferedOverHome() async throws {
        defer { removeRoot() }
        let backups = StalledBackups(backups())
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups
        app.offerWelcomeBack(waitingAtMost: .zero)
        await app.lookingForCopy?.value

        backups.letThrough()
        await app.copyLookUp?.value

        #expect(app.welcome == nil)
        #expect(app.lookingForCopy == nil)
    }

    /// Home at once when APEX holds a record: the launch never waits on iCloud then.
    @Test func anAppHoldingARecordNeverWaitsOnTheLookUp() async throws {
        defer { removeRoot() }
        try await backups().copyNow()
        let app = try fixture.app()
        app.backups = backups()

        app.offerWelcomeBack()

        #expect(app.lookingForCopy == nil)
        #expect(app.welcome == nil)
    }

    @Test func anEmptyAppWithACopyIsWelcomedBackWithTheNewestCopy() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups

        await offer(app)

        let welcome = try #require(app.welcome)
        #expect(welcome.moment == "Today, 2:00 PM")
        await welcome.read()
        #expect(welcome.detail.hasPrefix("0 workouts · 0 runs · "))
    }

    @Test func anAppHoldingARecordOrWithNoCopyIsNotWelcomedBack() async throws {
        defer { removeRoot() }
        let empty = fixture.appWithNoProgram()
        empty.backups = backups()
        await offer(empty)
        #expect(empty.welcome == nil)

        try await backups().copyNow()
        let holding = try fixture.app()
        holding.backups = backups()
        await offer(holding)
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

        await offer(app)
        try #require(app.welcome).startFresh()
        #expect(app.welcome == nil)

        await offer(app)
        await try #require(app.welcome).restore()
        #expect(app.welcome == nil)
        #expect(try fixture.store.holdsRecords())
    }

    /// Training written after the offer was made must never be replaced by Welcome back's Restore, which asks no
    /// dialog.
    @Test func welcomeBacksRestoreIsRefusedOnceAPEXHoldsARecord() async throws {
        defer { removeRoot() }
        let backups = backups()
        try await backups.copyNow()
        let app = fixture.appWithNoProgram()
        app.backups = backups
        await offer(app)
        let welcome = try #require(app.welcome)

        try fixture.store.startRun(of: "pillars", on: fixture.today.day)
        await welcome.restore()

        #expect(welcome.failure?.reason == WelcomeBackModel.notEmpty)
        #expect(try fixture.store.holdsRecords())
        #expect(app.welcome != nil)
    }
}
