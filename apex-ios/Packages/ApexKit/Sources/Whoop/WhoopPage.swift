import Foundation

/// One page of a WHOOP v2 collection: its records and the token of the next page, nil or empty on the last.
struct WhoopPage<Record: Decodable & Sendable>: Decodable, Sendable {
    let records: [Record]
    let nextToken: String?

    /// WHOOP's JSON, whose keys are snake case, as every WHOOP and Worker answer is read.
    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }
}
