import Core
import Training

/// The account's readings while it is connected, the fallback's otherwise: asked at every read, so Connect and
/// Disconnect switch Home's card at the next read.
struct ConnectedOrFallback: RecoverySource {
    let account: any RecoveryAccount & RecoverySource
    let fallback: (any RecoverySource)?

    private var current: (any RecoverySource)? { account.status() == .connected ? account : fallback }

    var name: String { current?.name ?? account.name }

    func recovery(on day: Day, days: Int) throws -> RecoveryReport? {
        try current?.recovery(on: day, days: days)
    }
}
