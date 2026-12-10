import Core

/// Where the app reads a day's recovery from: a wearable's service, or in a Debug build the sample numbers. Home's
/// Recovery card reads only this, so the source behind it can change without the card changing (AGENTS.md, "Hard
/// rules": everything outside the app is reached through a gateway). WHOOP's is behind it (`WhoopAccount`, segment 16).
public protocol RecoverySource: Sendable {
    /// Who measured it, as the card names it at its right: "Whoop".
    var name: String { get }

    /// Recovery on `day` and the `days - 1` days before it. Nil when the source has nothing for `day` itself.
    /// Throws when it cannot be read.
    ///
    /// Synchronous, as every read the screens make is (AGENTS.md, "Data"): a source answers from what the phone
    /// already holds. A source whose data lives on a server saves its days on the phone (`HealthDayStorage`) and
    /// brings them up to date on its own (`RecoveryAccount.update()`, which Home asks for at every read and reads
    /// again after).
    func recovery(on day: Day, days: Int) throws -> RecoveryReport?
}
