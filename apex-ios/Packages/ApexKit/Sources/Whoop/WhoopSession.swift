import Foundation
import OSLog

/// WHOOP's sign-in and every request made with it. An actor, so one refresh at a time: WHOOP's refresh tokens rotate,
/// and a second refresh with the old token would be refused and sign him out (the old app learned this:
/// `apex-rn/src/health/providers/whoop.ts`). Nothing here logs a token or an answer's body.
actor WhoopSession {
    private let configuration: WhoopConfiguration
    private let keeper: SignInKeeper
    private let web: any WebRequests
    private let now: @Sendable () -> Date
    /// The refresh under way, which every request waiting on a token shares.
    private var refreshing: Task<WhoopTokens, any Error>?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "Whoop")

    init(
        configuration: WhoopConfiguration,
        keeper: SignInKeeper,
        web: any WebRequests,
        now: @escaping @Sendable () -> Date
    ) {
        self.configuration = configuration
        self.keeper = keeper
        self.web = web
        self.now = now
    }

    /// Swaps the sign-in page's one-time code for tokens through the Worker, and keeps them as a new sign-in.
    func exchange(code: String) async throws {
        let body = ["code": code, "redirect_uri": configuration.redirect]
        try keeper.start(try await tokens(from: "token", body: body))
    }

    /// The answer to a GET of `path` with `query` on WHOOP's API, with a good token. A token WHOOP refuses is
    /// refreshed (unless another request already did) and the request made once more; a refresh WHOOP refuses
    /// throws `WhoopError.signedOut`.
    func get(_ path: String, query: [URLQueryItem]) async throws -> Data {
        var url = configuration.api.appending(path: path)
        url.append(queryItems: query)
        var refused: String?
        while true {
            let token = try await accessToken(refused: refused)
            var request = URLRequest(url: url)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await web.send(request)
            if response.statusCode == 401, refused == nil {
                refused = token
                continue
            }
            guard response.statusCode == 200 else {
                logger.error("WHOOP answered \(response.statusCode, privacy: .public) on \(path, privacy: .public)")
                throw WhoopError.status(response.statusCode)
            }
            return data
        }
    }

    /// The access token kept, refreshed first when it is about to stop, or when it is `refused`, the one WHOOP just
    /// turned away (a token another request refreshed meanwhile is used as it is).
    private func accessToken(refused: String?) async throws -> String {
        guard let (kept, number) = try keeper.read() else { throw WhoopError.notConnected }
        if kept.access != refused, kept.isFresh(at: now()) { return kept.access }
        return try await refreshed(from: kept, ofSignIn: number).access
    }

    /// One refresh, shared by every caller while it runs.
    private func refreshed(from kept: WhoopTokens, ofSignIn number: Int) async throws -> WhoopTokens {
        if let refreshing { return try await refreshing.value }
        let task = Task { try await self.refresh(kept, ofSignIn: number) }
        refreshing = task
        defer { refreshing = nil }
        return try await task.value
    }

    private func refresh(_ kept: WhoopTokens, ofSignIn number: Int) async throws -> WhoopTokens {
        let tokens: WhoopTokens
        do {
            tokens = try await self.tokens(from: "refresh", body: ["refresh_token": kept.refresh])
        } catch WhoopError.invalidGrant {
            // WHOOP refused the refresh token (revoked, or already used): the sign-in is dead. Anything else (the
            // network, a 5xx, the Worker refusing its key) keeps it for the next try.
            guard try keeper.forget(signIn: number) else { throw WhoopError.superseded }
            logger.notice("WHOOP refused the refresh: signed out")
            throw WhoopError.signedOut
        }
        guard try keeper.replace(with: tokens, ofSignIn: number) else { throw WhoopError.superseded }
        return tokens
    }

    /// A POST of `body` to the Worker's `route`, and the tokens it answers with. WHOOP's own refusal of a grant,
    /// which the Worker passes through as JSON, is `invalidGrant`; any other refusal is its status.
    private func tokens(from route: String, body: [String: String]) async throws -> WhoopTokens {
        guard !configuration.workerKey.isEmpty else { throw WhoopError.notConfigured }
        var request = URLRequest(url: configuration.worker.appending(path: route))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.workerKey, forHTTPHeaderField: configuration.workerKeyHeader)
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await web.send(request)
        guard response.statusCode == 200 else {
            // try?: an answer that is not OAuth's JSON (the Worker's own plain "Unauthorized") is no grant refused.
            let refusal = try? WhoopJSON.decoder.decode(WhoopJSON.Refusal.self, from: data)
            // OAuth's error code only ("invalid_grant"): it holds no token.
            let code = refusal?.error ?? "none"
            logger.error(
                "The Worker answered \(response.statusCode, privacy: .public) on \(route, privacy: .public), error \(code, privacy: .public)"
            )
            if response.statusCode == 400, refusal?.error == "invalid_grant" { throw WhoopError.invalidGrant }
            throw WhoopError.status(response.statusCode)
        }
        return WhoopTokens(try WhoopJSON.decoder.decode(WhoopTokens.Response.self, from: data), at: now())
    }
}
