import Core
import Foundation
import Synchronization
import Training

/// A wearable's account that reaches nothing: what the designed states and the tests plug in where the app has
/// WHOOP's. Its status, what Connect does and its readings are set by whoever makes it; its readings are the Home
/// demo's (`SampleRecovery`), never Ben's.
public final class StandInAccount: RecoveryAccount, RecoverySource {
    public let service = "WHOOP"
    public let name = "Whoop"
    private let state: Mutex<State>

    private struct State {
        var status: RecoveryAccountStatus
        var connecting: @Sendable () throws -> Void
        var updates = 0
    }

    /// `connecting` is what Connect does after the sheet: nothing (connected), or throw.
    public init(_ status: RecoveryAccountStatus, connecting: @escaping @Sendable () throws -> Void = {}) {
        state = Mutex(State(status: status, connecting: connecting))
    }

    /// How many updates were asked for.
    public var updates: Int { state.withLock { $0.updates } }

    public func status() -> RecoveryAccountStatus { state.withLock { $0.status } }

    /// The service signing him out, as WHOOP refusing a refresh does.
    public func signOut() { state.withLock { $0.status = .signedOut } }

    public func connect(through signIn: any WebSignIn) async throws {
        _ = try await signIn.signIn(at: URL(filePath: "/"), callbackScheme: "apex")
        try state.withLock { try $0.connecting() }
        state.withLock { $0.status = .connected }
    }

    public func disconnect() throws {
        state.withLock { $0.status = .notConnected }
    }

    public func update() async -> Bool {
        state.withLock {
            $0.updates += 1
            return $0.status == .connected
        }
    }

    public func recovery(on day: Day, days: Int) -> RecoveryReport? {
        status() == .connected ? SampleRecovery().recovery(on: day, days: days) : nil
    }
}
