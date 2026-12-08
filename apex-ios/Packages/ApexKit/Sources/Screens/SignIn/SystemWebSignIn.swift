import AuthenticationServices
import Core
import SwiftUI

/// The sign-in sheet's one conformer: Apple's secure sign-in sheet (Ben, 2026-12-08), through SwiftUI's
/// `webAuthenticationSession`, which the screen that asks hands in. The only file importing AuthenticationServices
/// (`scripts/gateways.txt`). The session catches the service's return to its callback scheme itself, inside the
/// sheet, so the app registers no URL scheme and no other app (the old APEX, which claims `apex`) can take the
/// answer. Ephemeral: the sheet keeps no cookies, so one sign-in never rides on another.
struct SystemWebSignIn: WebSignIn {
    let session: WebAuthenticationSession

    func signIn(at page: URL, callbackScheme: String) async throws -> URL {
        do {
            return try await session.authenticate(
                using: page,
                callback: .customScheme(callbackScheme),
                preferredBrowserSession: .ephemeral,
                additionalHeaderFields: [:]
            )
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            throw WebSignInCancelled()
        }
    }
}
