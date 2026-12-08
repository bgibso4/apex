import Core
import Foundation
import Synchronization
import Testing

@testable import Whoop

/// The Keychain in memory, able to fail.
final class MemoryVault: TokenVault {
    let tokens: Mutex<WhoopTokens?>

    init(_ tokens: WhoopTokens? = nil) {
        self.tokens = Mutex(tokens)
    }

    func read() throws -> WhoopTokens? { tokens.withLock { $0 } }
    func write(_ tokens: WhoopTokens) throws { self.tokens.withLock { $0 = tokens } }
    func delete() throws { tokens.withLock { $0 = nil } }
}

/// A Keychain that cannot be read, as before the phone's first unlock.
final class UnreadableVault: TokenVault {
    struct Locked: Error {}
    func read() throws -> WhoopTokens? { throw Locked() }
    func write(_ tokens: WhoopTokens) throws { throw Locked() }
    func delete() throws { throw Locked() }
}

/// The network, answering each request from `answer` by its path, and keeping every request it was sent.
final class ScriptedWeb: WebRequests {
    struct Sent: Sendable {
        let path: String
        let method: String
        let query: [String: String]
        let headers: [String: String]
        let body: [String: String]
    }

    private let answer: @Sendable (Sent) throws -> (Int, String)
    private let log = Mutex<[Sent]>([])

    init(answer: @escaping @Sendable (Sent) throws -> (Int, String)) {
        self.answer = answer
    }

    var sent: [Sent] { log.withLock { $0 } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = try #require(request.url)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let body = try request.httpBody.map { try JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
        let sent = Sent(
            path: url.path(),
            method: request.httpMethod ?? "GET",
            query: Dictionary(items.map { ($0.name, $0.value ?? "") }) { $1 },
            headers: request.allHTTPHeaderFields ?? [:],
            body: body
        )
        log.withLock { $0.append(sent) }
        let (status, json) = try answer(sent)
        let response = try #require(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
        return (Data(json.utf8), response)
    }
}

/// The sign-in sheet: sends him back as `back` says, given the page it was opened at.
@MainActor
final class StandInSignIn: WebSignIn {
    private let back: (URL) throws -> URL
    private(set) var opened: [URL] = []

    init(back: @escaping (URL) throws -> URL) {
        self.back = back
    }

    /// WHOOP's page signs him in: back with `code` and the page's own state.
    static func approving(code: String = "made-up-code") -> StandInSignIn {
        StandInSignIn { page in
            let items = URLComponents(url: page, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let state = items.first { $0.name == "state" }?.value ?? ""
            return try #require(URL(string: "apex://oauth/callback?code=\(code)&state=\(state)"))
        }
    }

    func signIn(at page: URL, callbackScheme: String) async throws -> URL {
        opened.append(page)
        return try back(page)
    }
}

/// A clock that tests move.
final class TestClock: Sendable {
    let moment: Mutex<Date>

    init(_ moment: Date = Date(timeIntervalSince1970: 1_787_227_200)) {  // 2026-08-20T12:00:00Z
        self.moment = Mutex(moment)
    }

    var now: @Sendable () -> Date { { self.moment.withLock { $0 } } }
    func advance(_ seconds: TimeInterval) { moment.withLock { $0 += seconds } }
}
