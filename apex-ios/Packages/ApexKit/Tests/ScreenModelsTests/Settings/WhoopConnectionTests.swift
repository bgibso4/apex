import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Settings' WHOOP row and Home's Recovery card over a wearable's account (segment 16): Connect, Connecting,
/// Connected and Disconnect, the lines the demo does not draw, and the card switching from the Debug sample to
/// WHOOP's readings and back. The account is a stand-in; WHOOP's own is held by `WhoopTests`.
struct WhoopConnectionTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    /// Home in a Debug build with `account`, Settings opened over it.
    private func settings(_ account: StandInAccount) throws -> (HomeModel, ConnectionModel) {
        let today = today
        let home = HomeModel(
            programs: ProgramsModel(programs: Program.samples, storage: store) { today.day },
            recovery: RecoverySources.app(isDebugBuild: true, account: account))
        home.recoveryAccount = account
        home.openSettings()
        guard case .settings(let settings) = home.path.last else { throw Unexpected() }
        return (home, try #require(settings.connection))
    }

    private struct Unexpected: Error {}

    @Test func notConnectedTheRowSaysConnectAndHomeShowsTheSample() throws {
        let (home, row) = try settings(StandInAccount(.notConnected))
        #expect(row.service == "WHOOP")
        #expect(row.action == .connect)
        #expect(row.line == nil)
        #expect(home.recovery?.source == "Sample")
    }

    @Test func connectingSignsInAndHomeReadsWhoop() async throws {
        let account = StandInAccount(.notConnected)
        let (home, row) = try settings(account)
        let sheet = Sheet()

        await row.connect(through: sheet)
        await home.recoveryUpdated()

        #expect(sheet.opened == 1)
        #expect(row.action == .connected)
        #expect(row.line == nil)
        #expect(home.recovery?.source == "Whoop")
        #expect(account.updates >= 1)
    }

    @Test func whileTheSheetIsOpenTheRowSaysConnecting() async throws {
        let (_, row) = try settings(StandInAccount(.notConnected))
        let sheet = Sheet()
        sheet.whileOpen = { #expect(row.action == .connecting) }
        await row.connect(through: sheet)
        #expect(sheet.opened == 1)
    }

    @Test func closingTheSheetSaysNothing() async throws {
        let (home, row) = try settings(StandInAccount(.notConnected))
        let sheet = Sheet()
        sheet.cancels = true

        await row.connect(through: sheet)

        #expect(row.action == .connect)
        #expect(row.line == nil)
        #expect(home.recovery?.source == "Sample")
    }

    @Test func aSignInThatFailsIsSaidUnderTheGroupUntilTheNextTap() async throws {
        struct Refused: Error {}
        let (_, row) = try settings(StandInAccount(.notConnected) { throw Refused() })

        await row.connect(through: Sheet())

        #expect(row.action == .connect)
        #expect(row.line == "Could not connect to WHOOP. Try again.")
    }

    @Test func connectedItsTapAsksAndDisconnectGoesBackToTheSample() async throws {
        let (home, row) = try settings(StandInAccount(.connected))
        #expect(row.action == .connected)
        #expect(home.recovery?.source == "Whoop")

        row.askDisconnect()
        #expect(row.asksDisconnect)
        row.disconnect()

        #expect(row.action == .connect)
        #expect(home.recovery?.source == "Sample")
    }

    @Test func connectOnlyFromConnect() async throws {
        let (_, row) = try settings(StandInAccount(.connected))
        let sheet = Sheet()
        await row.connect(through: sheet)
        #expect(sheet.opened == 0)
    }

    @Test func signedOutByTheServiceTheRowAsksToConnectAgain() async throws {
        let account = StandInAccount(.connected)
        let (home, row) = try settings(account)

        account.signOut()
        home.refresh()
        await home.recoveryUpdated()

        #expect(row.action == .connect)
        #expect(row.line == "WHOOP signed you out. Connect again.")
        #expect(home.recovery?.source == "Sample")
    }

    @Test func aBuildThatCannotReachWhoopSaysSoAndConnectsNothing() async throws {
        let (_, row) = try settings(StandInAccount(.unavailable))
        let sheet = Sheet()
        await row.connect(through: sheet)
        #expect(row.action == .unavailable)
        #expect(row.line == "WHOOP isn’t set up in this build.")
        #expect(sheet.opened == 0)
    }

    @Test func everyReadOfHomeAsksTheAccountForAnUpdate() async throws {
        let account = StandInAccount(.connected)
        let (home, _) = try settings(account)
        await home.recoveryUpdated()
        let before = account.updates
        home.refresh()
        await home.recoveryUpdated()
        #expect(account.updates == before + 1)
    }
}

/// The system's sign-in sheet, standing in: it opens and comes back, or is closed.
@MainActor private final class Sheet: WebSignIn {
    var opened = 0
    var cancels = false
    var whileOpen: () -> Void = {}

    func signIn(at page: URL, callbackScheme: String) async throws -> URL {
        opened += 1
        whileOpen()
        if cancels { throw WebSignInCancelled() }
        return page
    }
}
