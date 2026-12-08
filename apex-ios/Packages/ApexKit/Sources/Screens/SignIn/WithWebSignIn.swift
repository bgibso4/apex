import AuthenticationServices
import Core
import SwiftUI

/// Gives `content` the system's sign-in sheet, from where it is drawn, so a screen asks for a sign-in without
/// naming AuthenticationServices (`scripts/gateways.txt`: only this folder does).
struct WithWebSignIn<Content: View>: View {
    @Environment(\.webAuthenticationSession) private var session
    @ViewBuilder let content: (any WebSignIn) -> Content

    var body: some View {
        content(SystemWebSignIn(session: session))
    }
}
