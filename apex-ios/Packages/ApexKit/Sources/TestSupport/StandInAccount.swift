import Core
import Foundation
import Synchronization
import Training

/// A wearable's account that reaches nothing: what the designed states and the tests plug in where the app has
/// WHOOP's. Its status, what Connect does and whether it has readings yet are set by whoever makes it; its readings
/// are the Home demo's (`SampleRecovery`), never Ben's.
package final class StandInAccount: RecoveryAccount, RecoverySource {
    package let service = "WHOOP"
    package let name = "Whoop"
    private let state: Mutex<State>

    private struct State {
        var status: RecoveryAccountStatus
        var connecting: @Sendable () throws -> Void
        var hasReadings: Bool
        var updates = 0
    }

    /// `connecting` is what Connect does after the sheet: nothing (connected), or throw. Without `hasReadings` it
    /// has saved nothing yet, as on the first launch after Connect.
    package init(
        _ status: RecoveryAccountStatus,
        hasReadings: Bool = true,
        connecting: @escaping @Sendable () throws -> Void = {}
    ) {
        state = Mutex(State(status: status, connecting: connecting, hasReadings: hasReadings))
    }

    // periphery:ignore - the Mac tests' way to a first reading (HomeRecoveryTests)
    /// Its first readings arriving, as WHOOP's first update saves them.
    package func receiveReadings() { state.withLock { $0.hasReadings = true } }

    // periphery:ignore - read by the Mac tests (WhoopConnectionTests)
    /// How many updates were asked for.
    package var updates: Int { state.withLock { $0.updates } }

    package func status() -> RecoveryAccountStatus { state.withLock { $0.status } }

    // periphery:ignore - the Mac tests' way to a sign-out (WhoopConnectionTests)
    /// The service signing him out, as WHOOP refusing a refresh does.
    package func signOut() { state.withLock { $0.status = .signedOut } }

    package func connect(through signIn: any WebSignIn) async throws {
        _ = try await signIn.signIn(at: URL(filePath: "/"), callbackScheme: "apex")
        try state.withLock { try $0.connecting() }
        state.withLock { $0.status = .connected }
    }

    package func disconnect() throws {
        state.withLock { $0.status = .notConnected }
    }

    @MainActor package func update() async -> Bool {
        state.withLock {
            $0.updates += 1
            return $0.status == .connected
        }
    }

    package func recovery(on day: Day, days: Int) -> RecoveryReport? {
        let reads = state.withLock { $0.status == .connected && $0.hasReadings }
        return reads ? SampleRecovery().recovery(on: day, days: days) : nil
    }
}
