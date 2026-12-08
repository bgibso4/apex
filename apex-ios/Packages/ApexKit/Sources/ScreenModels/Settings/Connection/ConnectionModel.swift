import Core
import OSLog
import Observation
import Training

/// Settings' WHOOP row (segment 16; the Settings demo's Connections): Connect, in the accent, opens the service's
/// sign-in in Apple's sheet; "Connecting…" with a spinner while it signs in and the code is swapped; "Connected",
/// in grey, whose tap asks "Disconnect WHOOP?" in Apple's dialog. What the demo does not draw has plain words and a
/// line under the group (NEEDS BEN): a sign-in that failed, one the service ended, and a build that cannot reach it.
@Observable public final class ConnectionModel {
    /// What the row shows at its right.
    public enum Action: Equatable, Sendable {
        case connect
        case connecting
        case connected
        /// This build cannot reach the service: Connect, dimmed.
        case unavailable
    }

    /// "WHOOP", the row's name.
    public let service: String
    /// What the row shows.
    public var action: Action {
        if isConnecting { return .connecting }
        switch status {
        case .connected: return .connected
        case .notConnected, .signedOut: return .connect
        case .unavailable: return .unavailable
        }
    }
    /// The line under the group, when there is something to say.
    public var line: String? {
        if let problem { return problem }
        switch status {
        case .signedOut: return "WHOOP signed you out. Connect again."
        case .unavailable: return "WHOOP isn’t set up in this build."
        case .connected, .notConnected: return nil
        }
    }
    /// Disconnect's dialog is open.
    public var asksDisconnect = false
    /// The account was connected or disconnected: Home reads its card again and updates. Home sets it.
    var changed: () -> Void = {}

    private var status: RecoveryAccountStatus
    private var isConnecting = false
    /// What the last tap could not do, said under the group until the next.
    private var problem: String?
    private let account: any RecoveryAccount
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(account: any RecoveryAccount) {
        self.account = account
        service = account.service
        status = account.status()
    }

    /// Reads where the account stands again: an update may have found the service signed him out.
    func read() {
        status = account.status()
    }

    /// Connected's tap: the dialog.
    public func askDisconnect() {
        guard action == .connected else { return }
        asksDisconnect = true
    }

    /// Connect's tap: the service's sign-in in `signIn`, the system's sheet. Closing the sheet says nothing.
    public func connect(through signIn: any WebSignIn) async {
        guard action == .connect else { return }
        problem = nil
        isConnecting = true
        defer {
            isConnecting = false
            read()
        }
        do {
            try await account.connect(through: signIn)
            changed()
        } catch is WebSignInCancelled {
            return
        } catch {
            logger.error("\(self.service, privacy: .public) could not be connected: \(error, privacy: .public)")
            problem = "Could not connect to \(service). Try again."
        }
    }

    /// Disconnect, in the dialog.
    public func disconnect() {
        problem = nil
        do {
            try account.disconnect()
            changed()
        } catch {
            logger.error("\(self.service, privacy: .public) could not be disconnected: \(error, privacy: .public)")
            problem = "Could not disconnect \(service)."
        }
        read()
    }
}
