/// `/v2/activity/sleep` (developer.whoop.com/api): a night's sleep or a nap. Only the fields the app reads.
struct WhoopSleep: Decodable, Sendable {
    let id: String
    /// When he woke, as WHOOP writes it ("2022-04-24T10:25:44.774Z").
    let end: String
    /// The phone's offset from UTC where he slept ("-05:00").
    let timezoneOffset: String
    let nap: Bool
    let score: Score?

    struct Score: Decodable, Sendable {
        let sleepPerformancePercentage: Double?
        let respiratoryRate: Double?
        let stageSummary: StageSummary?
    }

    /// How long each stage lasted, in milliseconds.
    struct StageSummary: Decodable, Sendable {
        let totalLightSleepTimeMilli: Double?
        let totalSlowWaveSleepTimeMilli: Double?
        let totalRemSleepTimeMilli: Double?
    }
}
