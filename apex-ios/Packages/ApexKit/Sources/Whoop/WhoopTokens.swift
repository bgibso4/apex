import Foundation

/// WHOOP's sign-in, as the Keychain keeps it: never logged, never anywhere else.
struct WhoopTokens: Codable, Equatable, Sendable {
    let access: String
    let refresh: String
    /// When `access` stops working.
    let expires: Date

    /// The Worker's answer, which is WHOOP's token response passed through (snake-case keys).
    struct Response: Decodable {
        let accessToken: String
        let refreshToken: String
        let expiresIn: Double
    }

    init(access: String, refresh: String, expires: Date) {
        self.access = access
        self.refresh = refresh
        self.expires = expires
    }

    init(_ response: Response, at now: Date) {
        self.init(
            access: response.accessToken,
            refresh: response.refreshToken,
            expires: now.addingTimeInterval(response.expiresIn)
        )
    }

    /// Whether `access` is good for another minute: a request never starts on a token about to stop.
    func isFresh(at now: Date) -> Bool { expires.timeIntervalSince(now) > 60 }
}
