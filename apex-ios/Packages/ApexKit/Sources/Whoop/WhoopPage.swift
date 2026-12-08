/// One page of a WHOOP v2 collection: its records and the token of the next page, nil or empty on the last.
struct WhoopPage<Record: Decodable & Sendable>: Decodable, Sendable {
    let records: [Record]
    let nextToken: String?
}
