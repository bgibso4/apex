import Foundation

/// The gateway to the system's secure sign-in sheet, where a service's own page signs him in and hands back a
/// one-time code (segment 16, WHOOP: Ben, 2026-12-08, "sounds good" to Apple's secure sign-in sheet). The app uses
/// only this; its one conformer (`SystemWebSignIn`, in `Screens/SignIn/`, the only place importing
/// AuthenticationServices) is made by the screen that asks, at the tap, and tests plug in a stand-in.
@MainActor
public protocol WebSignIn: Sendable {
    /// Opens `page` in the sheet and waits for the service to send him back to an address of `callbackScheme`,
    /// which it returns. Throws `WebSignInCancelled` when he closes the sheet, any other error when it fails.
    func signIn(at page: URL, callbackScheme: String) async throws -> URL
}

/// He closed the sign-in sheet: nothing failed, and nothing is said.
public struct WebSignInCancelled: Error, Equatable {
    public init() {}
}
