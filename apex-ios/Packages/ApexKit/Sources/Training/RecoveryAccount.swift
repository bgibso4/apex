import Core

/// A connection to a wearable's service, as Settings shows it and Home keeps it up to date: in the app's terms, with
/// nothing of the service's in it (segment 16; AGENTS.md, "Hard rules": everything outside the app is reached through
/// a gateway). WHOOP's is the first, behind it; its readings are read through `RecoverySource`.
public protocol RecoveryAccount: Sendable {
    /// The service as Settings names its row: "WHOOP".
    var service: String { get }

    /// Whether it is connected, as the phone holds it. Asks nothing of the network.
    func status() -> RecoveryAccountStatus

    /// Signs him in to the service in `signIn`, the system's sheet, and keeps the sign-in on the phone. Throws
    /// `WebSignInCancelled` when he closes the sheet, any other error when it fails; either way nothing is kept.
    func connect(through signIn: any WebSignIn) async throws

    /// Forgets the sign-in: the service is no longer read. What it saved stays, his history (Ben, 2026-12-09, pick
    /// 2A, `docs/decisions/2026-12-09-daily-health/`).
    func disconnect() throws

    /// Brings the readings saved on the phone up to date. True when they changed, so the screens read again. A
    /// read that fails keeps what was saved (offline) or, when the service has signed him out, leaves the account to be
    /// connected again (`RecoveryAccountStatus.signedOut`). Never throws: there is nothing for a screen to say.
    /// On the main actor: it saves, and storage's bell rings on the thread that wrote, where the app listens.
    @MainActor func update() async -> Bool
}

/// Where a `RecoveryAccount` stands.
public enum RecoveryAccountStatus: Equatable, Sendable {
    /// This build cannot reach the service (WHOOP's: built without the Worker's key).
    case unavailable
    case notConnected
    case connected
    /// It was connected, and the service refused the sign-in since: he connects again.
    case signedOut
}
