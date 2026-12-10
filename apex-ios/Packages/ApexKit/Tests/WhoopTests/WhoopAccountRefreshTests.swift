import Core
import Foundation
import Synchronization
import Testing
import Training

@testable import Whoop

/// Refreshing WHOOP's sign-in: once for many reads, what signs him out and what never does, and Disconnect or a new
/// sign-in coming while a refresh waits on the Worker.
extension WhoopAccountTests {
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
        #expect(try whoop.recovery(on: WhoopFixtures.thursday, days: 7) != nil)
    }

    @Test func aRefreshWhoopRefusesSignsHimOutToConnectAgain() async throws {
        let vault = MemoryVault(staleTokens())
        let web = ScriptedWeb { sent in
            sent.path == "/v1/auth/whoop/refresh"
                ? (400, #"{"error": "invalid_grant"}"#) : try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)

        #expect(await whoop.update(), "the screens read again, and the card goes")

        #expect(whoop.status() == .signedOut)
        #expect(try vault.read() == nil)
        #expect(try whoop.recovery(on: WhoopFixtures.thursday, days: 7) == nil)
        #expect(await whoop.update() == false)
    }

    /// The Worker refusing its own key (rotated, or a build with an old one) is no sign-out: the sign-in is kept.
    @Test(arguments: [(401, "Unauthorized"), (403, "Forbidden"), (400, #"{"error": "Missing refresh_token"}"#)])
    func aRefusalThatIsNotWhoopsKeepsTheSignIn(status: Int, body: String) async throws {
        let vault = MemoryVault(staleTokens())
        let web = ScriptedWeb { sent in
            sent.path == "/v1/auth/whoop/refresh" ? (status, body) : try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)

        #expect(await whoop.update() == false)

        #expect(whoop.status() == .connected)
        #expect(try vault.read()?.refresh == "kept-refresh")
    }

    @Test func aDisconnectWhileARefreshWaitsStaysDisconnected() async throws {
        let vault = MemoryVault(staleTokens())
        let held = Mutex<WhoopAccount?>(nil)
        let web = ScriptedWeb { sent in
            if sent.path == "/v1/auth/whoop/refresh" { try held.withLock { try $0?.disconnect() } }
            return try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: vault, web: web)
        held.withLock { $0 = whoop }

        #expect(await whoop.update() == false)

        #expect(try vault.read() == nil, "the refreshed tokens are not written back")
        #expect(whoop.status() == .notConnected)
        #expect(try whoop.recovery(on: WhoopFixtures.thursday, days: 7) == nil)
    }

    @Test func anOldRefreshWhoopRefusesNeverEndsTheSignInMadeSince() async throws {
        let vault = MemoryVault(staleTokens())
        let held = Mutex<WhoopAccount?>(nil)
        let newer = WhoopTokens(
            access: "newer", refresh: "newer-refresh", expires: clock.now().addingTimeInterval(3600))
        let web = ScriptedWeb { sent in
            guard sent.path == "/v1/auth/whoop/refresh" else { return try WhoopFixtures.answers(sent) }
            // Disconnected and signed in again while the old refresh waited on the Worker.
            try held.withLock { try $0?.disconnect() }
            try vault.write(newer)
            return (400, #"{"error": "invalid_grant"}"#)
        }
        let whoop = account(vault: vault, web: web)
        held.withLock { $0 = whoop }

        _ = await whoop.update()

        #expect(try vault.read() == newer)
        #expect(whoop.status() != .signedOut)
    }

    @Test func threeReadsRefusedTogetherRefreshOnce() async throws {
        let web = ScriptedWeb { sent in
            if sent.path.hasPrefix("/developer"), sent.headers["Authorization"] == "Bearer kept-access" {
                return (401, "{}")
            }
            return try WhoopFixtures.answers(sent)
        }
        let whoop = account(vault: MemoryVault(freshTokens()), web: web)
        #expect(await whoop.update())
        #expect(web.sent.filter { $0.path == "/v1/auth/whoop/refresh" }.count == 1)
    }

    @Test func aKeychainThatCannotBeReadIsNotTakenForNoSignIn() {
        #expect(account(vault: UnreadableVault()).status() == .connected)
    }

    @Test func aRefreshThatFailsOnTheServerKeepsTheSignInAndTheSavedDays() async throws {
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
        #expect(try whoop.recovery(on: WhoopFixtures.thursday, days: 7) != nil)
    }

    @Test func offlineTheSavedDaysStayAndNothingIsLost() async throws {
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
        #expect(try whoop.recovery(on: WhoopFixtures.thursday, days: 7)?.days.last?.percent == 72)
    }
}
