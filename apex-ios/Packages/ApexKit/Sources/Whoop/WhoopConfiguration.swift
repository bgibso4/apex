import Foundation

/// Where WHOOP and the Worker are, and what the app asks WHOOP for. The Worker's key is the built app's alone: the
/// build copies it from the Mac's login Keychain into the built Info.plist (`scripts/whoop-worker-key.sh`; Ben,
/// 2026-12-08), and it is never in the repo. Without it WHOOP is unavailable and nothing is sent.
public struct WhoopConfiguration: Sendable {
    /// The Worker that holds WHOOP's client secret and swaps a code or a refresh token for tokens (the old app's,
    /// unchanged: `workers/health-api/src/routes/oauth.ts`).
    let worker = URL(string: "https://apex-health-api.bgibso4.workers.dev/v1/auth/whoop")!
    /// The header the Worker checks (`workers/health-api/src/middleware/auth.ts`) and its value.
    let workerKeyHeader = "X-API-Key"
    let workerKey: String
    /// WHOOP's sign-in page and its data.
    let authorize = URL(string: "https://api.prod.whoop.com/oauth/oauth2/auth")!
    let api = URL(string: "https://api.prod.whoop.com/developer")!
    /// The app's client at WHOOP, public by design (the old app's `apex-rn/app/settings.tsx`); its secret is the
    /// Worker's alone.
    let clientID = "bd642103-b2cd-4fa9-a570-f09608b32be4"
    /// The address registered at WHOOP's developer portal. The sign-in sheet catches it itself, so the app
    /// registers no URL scheme (`SystemWebSignIn`).
    let callbackScheme = "apex"
    var redirect: String { "\(callbackScheme)://oauth/callback" }
    /// Recovery, sleep and cycles (strain), and `offline` for a refresh token.
    let scopes = "read:recovery read:cycles read:sleep offline"

    public init(workerKey: String) {
        self.workerKey = workerKey
    }
}
