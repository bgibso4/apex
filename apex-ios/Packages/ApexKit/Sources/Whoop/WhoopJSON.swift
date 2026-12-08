import Foundation

/// How every answer of WHOOP and the Worker is read: WHOOP's keys are snake case.
enum WhoopJSON {
    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }

    /// An OAuth error answer, `{"error": "invalid_grant"}`.
    struct Refusal: Decodable {
        let error: String
    }
}
