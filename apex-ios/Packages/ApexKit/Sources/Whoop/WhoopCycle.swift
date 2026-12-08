/// `/v2/cycle` (developer.whoop.com/api): from one sleep to the next, with the day's strain so far. Only the fields
/// the app reads.
struct WhoopCycle: Decodable, Sendable {
    let id: Int64
    let score: Score?

    struct Score: Decodable, Sendable {
        let strain: Double
    }
}
