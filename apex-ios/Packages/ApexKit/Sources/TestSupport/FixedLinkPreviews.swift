import Core
import Foundation

/// The link previews' stand-in for Mac tests and designed states: each address's preview as given, at once, and a
/// failure for any other; it never reaches the network. What it was asked, in order, is kept for a test to read.
@MainActor
package final class FixedLinkPreviews: LinkPreviews {
    package private(set) var asked: [URL] = []
    private let answers: [String: LinkPreview]

    /// `answers` by the address as kept (`https://youtu.be/abc`).
    package init(_ answers: [String: LinkPreview] = [:]) {
        self.answers = answers
    }

    package func preview(of address: URL) async throws -> LinkPreview {
        asked.append(address)
        guard let answer = answers[address.absoluteString] else { throw NoAnswer() }
        return answer
    }

    struct NoAnswer: Error {}
}
