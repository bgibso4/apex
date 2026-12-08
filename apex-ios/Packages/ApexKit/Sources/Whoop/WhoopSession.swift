import Foundation
import OSLog

/// WHOOP's sign-in and every request made with it. An actor, so one refresh at a time: WHOOP's refresh tokens rotate,
/// and a second refresh with the old token would be refused and sign him out (the old app learned this:
/// `apex-rn/src/health/providers/whoop.ts`). Nothing here logs a token or an answer's body.
actor WhoopSession {
    private let configuration: WhoopConfiguration
    private let vault: any TokenVault
    private let web: any WebRequests
    private let now: @Sendable () -> Date
    /// The refresh under way, which every request waiting on a token shares.
    private var refreshing: Task<WhoopTokens, any Error>?
    private let logger = Logger(subsystem: "com.cadre.apex", category: "Whoop")

    init(
        configuration: WhoopConfiguration,
        vault: any TokenVault,
        web: any WebRequests,
        now: @escaping @Sendable () -> Date
    ) {
        self.configuration = configuration
        self.vault = vault
        self.web = web
        self.now = now
    }

    /// Swaps the sign-in page's one-time code for tokens through the Worker, and keeps them.
    func exchange(code: String) async throws {
        let body = ["code": code, "redirect_uri": configuration.redirect]
        let tokens = try await tokens(from: "token", body: body)
        try vault.write(tokens)
    }

    /// The answer to a GET of `path` with `query` on WHOOP's API, with a good token. A token WHOOP refuses is
    /// refreshed once and the request made again; a refresh WHOOP refuses throws `WhoopError.signedOut`.
    func get(_ path: String, query: [URLQueryItem]) async throws -> Data {
        var url = configuration.api.appending(path: path)
        url.append(queryItems: query)
        var refused = false
        while true {
            var request = URLRequest(url: url)
            request.setValue(
                "Bearer \(try await accessToken(refreshing: refused))", forHTTPHeaderField: "Authorization")
            let (data, response) = try await web.send(request)
            if response.statusCode == 401, !refused {
                refused = true
                continue
            }
            guard response.statusCode == 200 else {
                logger.error("WHOOP answered \(response.statusCode, privacy: .public) on \(path, privacy: .public)")
                throw WhoopError.status(response.statusCode)
            }
            return data
        }
    }

    /// The access token kept, refreshed first when it is about to stop or `refreshing` says WHOOP refused it.
    private func accessToken(refreshing force: Bool) async throws -> String {
        guard let kept = try vault.read() else { throw WhoopError.notConnected }
        if !force, kept.isFresh(at: now()) { return kept.access }
        return try await refreshed(from: kept).access
    }

    /// One refresh, shared by every caller while it runs.
    private func refreshed(from kept: WhoopTokens) async throws -> WhoopTokens {
        if let refreshing { return try await refreshing.value }
        let task = Task { try await self.refresh(kept) }
        refreshing = task
        defer { refreshing = nil }
        return try await task.value
    }

    private func refresh(_ kept: WhoopTokens) async throws -> WhoopTokens {
        do {
            let tokens = try await tokens(from: "refresh", body: ["refresh_token": kept.refresh])
            try vault.write(tokens)
            return tokens
        } catch WhoopError.status(let status) where [400, 401, 403].contains(status) {
            // WHOOP refused the refresh token (revoked, or already used): the sign-in is dead. Anything else, the
            // network or a server's 5xx, keeps it for the next try.
            logger.notice("WHOOP refused the refresh (\(status, privacy: .public)): signed out")
            try vault.delete()
            throw WhoopError.signedOut
        }
    }

    /// A POST of `body` to the Worker's `route`, and the tokens it answers with.
    private func tokens(from route: String, body: [String: String]) async throws -> WhoopTokens {
        guard !configuration.workerKey.isEmpty else { throw WhoopError.notConfigured }
        var request = URLRequest(url: configuration.worker.appending(path: route))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.workerKey, forHTTPHeaderField: configuration.workerKeyHeader)
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await web.send(request)
        guard response.statusCode == 200 else {
            logger.error("The Worker answered \(response.statusCode, privacy: .public) on \(route, privacy: .public)")
            throw WhoopError.status(response.statusCode)
        }
        return WhoopTokens(try WhoopPage<WhoopCycle>.decoder.decode(WhoopTokens.Response.self, from: data), at: now())
    }
}
