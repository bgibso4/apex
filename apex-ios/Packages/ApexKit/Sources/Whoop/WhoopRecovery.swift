/// `/v2/recovery` (developer.whoop.com/api): the morning's recovery, of the cycle that began with the night's sleep.
/// Only the fields the app reads; kept inside this module, so the rest of the app sees only `RecoveryReport`.
struct WhoopRecovery: Decodable, Sendable {
    let cycleId: Int64
    let sleepId: String?
    let scoreState: String
    let score: Score?

    struct Score: Decodable, Sendable {
        let recoveryScore: Double
    }
}
