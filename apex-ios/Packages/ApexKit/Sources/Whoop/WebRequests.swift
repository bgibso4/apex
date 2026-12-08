import Foundation

/// The network, for WHOOP and the Worker: `URLSession` in the app (`SystemWebRequests`), a stand-in in tests that
/// answers from made-up fixtures.
protocol WebRequests: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}
