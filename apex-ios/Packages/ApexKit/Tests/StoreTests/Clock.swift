import Foundation
import Synchronization

/// A clock for a test: it gives the instants it was made with, one per reading, and the last one from then on.
final class Clock: Sendable {
    private let instants: Mutex<[Date]>

    /// `texts` are instants as the database writes them: `2026-08-20T14:03:27.123Z`.
    init(_ texts: [String]) throws {
        let style = Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .gmt)
        instants = Mutex(try texts.map { try Date($0, strategy: style) })
    }

    func now() -> Date {
        instants.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
    }
}

/// A clock a test moves on: it reads the instant last set.
final class SetClock: Sendable {
    private let instant: Mutex<Date>

    init(_ start: Date) { instant = Mutex(start) }

    func now() -> Date { instant.withLock { $0 } }

    func set(_ moment: Date) { instant.withLock { $0 = moment } }
}
