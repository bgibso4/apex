import Core

/// Where the app reads a day's recovery from: a wearable's service, or in a Debug build the sample numbers. Home's
/// Recovery card reads only this, so the source behind it can change without the card changing (AGENTS.md, "Hard
/// rules": everything outside the app is reached through a gateway). Whoop's arrives with segment 16, behind it.
public protocol RecoverySource: Sendable {
    /// Who measured it, as the card names it at its right: "Whoop".
    var name: String { get }

    /// Recovery on `day` and the `days - 1` days before it. Nil when the source has nothing for `day` itself.
    /// Throws when it cannot be read.
    func recovery(on day: Day, days: Int) throws -> RecoveryReport?
}
