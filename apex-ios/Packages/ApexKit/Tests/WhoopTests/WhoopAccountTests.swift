import Core
import Foundation
import Synchronization
import Testing
import Training

@testable import Whoop

@MainActor @Suite struct WhoopAccountTests {
    private let clock = TestClock()
    private let configuration = WhoopConfiguration(workerKey: "test-key")

    private func account(
        vault: MemoryVault = MemoryVault(),
        web: ScriptedWeb = ScriptedWeb(answer: WhoopFixtures.answers),
        configuration: WhoopConfiguration? = nil
    ) -> WhoopAccount {
        WhoopAccount(
            configuration: configuration ?? self.configuration,
            vault: vault,
            web: web,
            now: clock.now
        )
    }

    /// Tokens good for an hour from the clock's now.
    private func freshTokens() -> WhoopTokens {
        WhoopTokens(access: "kept-access", refresh: "kept-refresh", expires: clock.now().addingTimeInterval(3600))
    }

    /// Tokens that stopped working a minute ago.
    private func staleTokens() -> WhoopTokens {
        WhoopTokens(access: "kept-access", refresh: "kept-refresh", expires: clock.now().addingTimeInterval(-60))
    }

    /// WHOOP sending him back with `query`.
    private func callback(_ query: String) throws -> URL {
        try #require(URL(string: "apex://oauth/callback?\(query)"))
    }

    // MARK: Not connected

    @Test func withNoSignInKeptItIsNotConnectedAndAsksNothing() async {
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let whoop = account(web: web)
        #expect(whoop.status() == .notConnected)
        #expect(await whoop.update() == false)
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) == nil)
        #expect(web.sent.isEmpty)
    }

    @Test func aSignInKeptFromBeforeIsConnectedAtLaunch() {
        #expect(account(vault: MemoryVault(freshTokens())).status() == .connected)
    }

    // MARK: Connect

    @Test func connectOpensWhoopsPageAndKeepsTheTokensTheWorkerSwapsTheCodeFor() async throws {
        let vault = MemoryVault()
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let signIn = StandInSignIn.approving(code: "code-1")
        let whoop = account(vault: vault, web: web)

        try await whoop.connect(through: signIn)

        let page = try #require(signIn.opened.first)
        let items = Dictionary(
            (URLComponents(url: page, resolvingAgainstBaseURL: false)?.queryItems ?? []).map { ($0.name, $0.value) },
            uniquingKeysWith: { $1 })
        #expect(page.host() == "api.prod.whoop.com")
        #expect(items["redirect_uri"] == "apex://oauth/callback")
        #expect(items["response_type"] == "code")
        #expect(items["scope"]??.contains("offline") == true)
        #expect((items["state"]??.count ?? 0) >= 8)
        let exchange = try #require(web.sent.first)
        #expect(exchange.path == "/v1/auth/whoop/token")
        #expect(exchange.method == "POST")
        #expect(exchange.headers["X-API-Key"] == "test-key")
        #expect(exchange.body == ["code": "code-1", "redirect_uri": "apex://oauth/callback"])
        #expect(try vault.read()?.access == "new-access")
        #expect(try vault.read()?.expires == clock.now().addingTimeInterval(3600))
        #expect(whoop.status() == .connected)
    }

    @Test func closingTheSheetKeepsNothingAndSaysItWasClosed() async throws {
        let vault = MemoryVault()
        let whoop = account(vault: vault)
        let signIn = StandInSignIn { _ in throw WebSignInCancelled() }
        await #expect(throws: WebSignInCancelled.self) { try await whoop.connect(through: signIn) }
        #expect(try vault.read() == nil)
        #expect(whoop.status() == .notConnected)
    }

    @Test func anAnswerOfAnotherSignInIsRefused() async throws {
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let vault = MemoryVault()
        let whoop = account(vault: vault, web: web)
        let signIn = StandInSignIn { _ in try callback("code=c&state=someone-else") }
        await #expect(throws: WhoopError.badCallback) { try await whoop.connect(through: signIn) }
        #expect(web.sent.isEmpty)
        #expect(try vault.read() == nil)
    }

    @Test func aSignInWhoopDeclinedIsRefused() async throws {
        let whoop = account()
        let signIn = StandInSignIn { _ in try callback("error=access_denied") }
        await #expect(throws: WhoopError.badCallback) { try await whoop.connect(through: signIn) }
        #expect(whoop.status() == .notConnected)
    }

    @Test func aWorkerThatRefusesTheCodeKeepsNothing() async throws {
        let vault = MemoryVault()
        let whoop = account(vault: vault, web: ScriptedWeb { _ in (400, #"{"error": "invalid_grant"}"#) })
        await #expect(throws: WhoopError.status(400)) { try await whoop.connect(through: StandInSignIn.approving()) }
        #expect(try vault.read() == nil)
        #expect(whoop.status() == .notConnected)
    }

    @Test func aBuildWithoutTheWorkersKeyOpensNothing() async {
        let signIn = StandInSignIn.approving()
        let whoop = account(configuration: WhoopConfiguration(workerKey: ""))
        #expect(whoop.status() == .unavailable)
        await #expect(throws: WhoopError.notConfigured) { try await whoop.connect(through: signIn) }
        #expect(signIn.opened.isEmpty)
    }

    // MARK: Update

    @Test func anUpdateReadsTheMonthWithTheKeptTokenAndTheCardReadsIt() async throws {
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let whoop = account(vault: MemoryVault(freshTokens()), web: web)

        #expect(await whoop.update())

        #expect(
            Set(web.sent.map(\.path)) == [
                "/developer/v2/recovery", "/developer/v2/activity/sleep", "/developer/v2/cycle",
            ])
        #expect(web.sent.allSatisfy { $0.headers["Authorization"] == "Bearer kept-access" })
        #expect(web.sent.allSatisfy { $0.query["start"] == "2026-07-20T12:00:00Z" && $0.query["limit"] == "25" })
        let report = try #require(whoop.recovery(on: WhoopFixtures.thursday, days: 7))
        #expect(report.days.last == RecoveryReport.Score(day: WhoopFixtures.thursday, percent: 72))
        #expect(report.sleep == 88)
        #expect(report.strain == 6.24)
        #expect(report.thirtyDayAverage == 56)
    }

    @Test func anUpdateFollowsEveryPage() async throws {
        let web = ScriptedWeb { sent in
            guard sent.path == "/developer/v2/recovery" else { return try WhoopFixtures.answers(sent) }
            return sent.query["nextToken"] == "page-2"
                ? (200, WhoopFixtures.recoveries)
                : (200, #"{"records": [], "next_token": "page-2"}"#)
        }
        let whoop = account(vault: MemoryVault(freshTokens()), web: web)
        _ = await whoop.update()
        #expect(web.sent.filter { $0.path == "/developer/v2/recovery" }.count == 2)
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) != nil)
    }

    @Test func aStaleTokenIsRefreshedOnceForTheThreeReadsAndTheNewOneKept() async throws {
        let vault = MemoryVault(staleTokens())
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let whoop = account(vault: vault, web: web)

        #expect(await whoop.update())

        let refreshes = web.sent.filter { $0.path == "/v1/auth/whoop/refresh" }
        #expect(refreshes.count == 1)
        #expect(refreshes.first?.body == ["refresh_token": "kept-refresh"])
        #expect(refreshes.first?.headers["X-API-Key"] == "test-key")
        #expect(
            web.sent.filter { $0.path.hasPrefix("/developer") }.allSatisfy {
                $0.headers["Authorization"] == "Bearer new-access"
            })
        #expect(try vault.read()?.refresh == "new-refresh")
        #expect(whoop.status() == .connected)
    }

    @Test func aTokenWhoopRefusesIsRefreshedAndTheReadMadeAgain() async throws {
        let web = ScriptedWeb { sent in
            if sent.path.hasPrefix("/developer"), sent.headers["Authorization"] == "Bearer kept-access" {
                return (401, "{}")
            }
            return try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: MemoryVault(freshTokens()), web: web)
        #expect(await whoop.update())
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) != nil)
    }

    @Test(arguments: [400, 401, 403])
    func aRefreshWhoopRefusesSignsHimOutToConnectAgain(status: Int) async throws {
        let vault = MemoryVault(staleTokens())
        let web = ScriptedWeb { sent in
            sent.path == "/v1/auth/whoop/refresh"
                ? (status, #"{"error": "invalid_grant"}"#) : try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)

        #expect(await whoop.update(), "the screens read again, and the card goes")

        #expect(whoop.status() == .signedOut)
        #expect(try vault.read() == nil)
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) == nil)
        #expect(await whoop.update() == false)
    }

    @Test func aRefreshThatFailsOnTheServerKeepsTheSignInAndTheCopy() async throws {
        let vault = MemoryVault(freshTokens())
        let failing = Mutex(false)
        let web = ScriptedWeb { sent in
            if failing.withLock({ $0 }), sent.path == "/v1/auth/whoop/refresh" { return (502, "{}") }
            return try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)
        _ = await whoop.update()
        failing.withLock { $0 = true }
        clock.advance(2 * 3600)

        #expect(await whoop.update() == false)

        #expect(whoop.status() == .connected)
        #expect(try vault.read()?.refresh == "kept-refresh")
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) != nil)
    }

    @Test func offlineTheCopyStaysAndNothingIsLost() async throws {
        let offline = Mutex(false)
        let kept = freshTokens()
        let vault = MemoryVault(kept)
        let web = ScriptedWeb { sent in
            if offline.withLock({ $0 }) { throw URLError(.notConnectedToInternet) }
            return try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)
        _ = await whoop.update()
        offline.withLock { $0 = true }
        clock.advance(WhoopAccount.pause)

        #expect(await whoop.update() == false)

        #expect(whoop.status() == .connected)
        #expect(try vault.read() == kept)
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7)?.days.last?.percent == 72)
    }

    @Test func anUpdateSoonAfterTheLastAsksNothing() async {
        let web = ScriptedWeb(answer: WhoopFixtures.answers)
        let whoop = account(vault: MemoryVault(freshTokens()), web: web)
        _ = await whoop.update()
        clock.advance(WhoopAccount.pause - 1)
        #expect(await whoop.update() == false)
        #expect(web.sent.count == 3)
        clock.advance(1)
        #expect(await whoop.update() == false, "the same readings: nothing changed")
        #expect(web.sent.count == 6)
    }

    // MARK: Disconnect

    @Test func disconnectForgetsTheSignInAndTheReadings() async throws {
        let vault = MemoryVault(freshTokens())
        let whoop = account(vault: vault)
        _ = await whoop.update()

        try whoop.disconnect()

        #expect(whoop.status() == .notConnected)
        #expect(try vault.read() == nil)
        #expect(whoop.recovery(on: WhoopFixtures.thursday, days: 7) == nil)
    }
}
