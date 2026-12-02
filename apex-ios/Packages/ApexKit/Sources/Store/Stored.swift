import Core
import Foundation

/// How each kind of value is written in the database: one format per kind, everywhere, and the `GLOB` pattern a
/// table's `CHECK` holds it to. A pattern here is part of every migration that has used it: once such a migration
/// has merged the pattern never changes (`MigrationTests.theSchemaIsTheCommittedOne` would fail).
enum Stored {
    private static let digit = "[0-9]"
    private static let hex = "[0-9a-f]"

    /// A record's id: a UUID as RFC 9562 writes it, in lowercase, `0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b`.
    /// Text, so the file reads the same in any SQLite tool and in a backup; lowercase only, so one id never has
    /// two spellings that differ as text.
    static let idShape = [8, 4, 4, 4, 12].map { String(repeating: hex, count: $0) }.joined(separator: "-")

    /// A moment: UTC, to the millisecond, `2026-08-20T14:03:27.123Z`. One width, so text order is time order.
    static let instantShape = "\(dayShape)T\(digit)\(digit):\(digit)\(digit):\(digit)\(digit).\(digit)\(digit)\(digit)Z"

    /// What a slug may not hold: anything but a lowercase letter, a digit or a hyphen (`barbell-row`: an exercise's
    /// id, its name in lowercase with hyphens). A column of one checks `<> ''` and `NOT GLOB` this. Migration `v6`
    /// wrote it out by hand before it was here; `v7` is the first built from it.
    static let notSlugShape = "*[^a-z0-9-]*"

    /// A calendar day, `2026-08-03` (`Day.iso`): a day in a plan is not a moment and has no time zone.
    static let dayShape = "\(digit)\(digit)\(digit)\(digit)-\(digit)\(digit)-\(digit)\(digit)"

    private static let instantStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .gmt)

    /// The moment a column holds. What a table's check cannot see (a month 13) is reported, never guessed.
    static func date(_ text: String) throws -> Date {
        // try?: the parser's own error says less than the text itself, which the store's error carries.
        guard let date = try? Date(text, strategy: instantStyle) else { throw StoreError.notAMoment(text) }
        return date
    }

    static func id(_ uuid: UUID) -> String { uuid.uuidString.lowercased() }

    /// The id a column holds. What a table's check cannot see is reported, never guessed.
    static func uuid(_ text: String) throws -> UUID {
        guard let uuid = UUID(uuidString: text) else { throw StoreError.notAnID(text) }
        return uuid
    }

    /// To the nearest millisecond. The format itself cuts a moment short, and a moment a hair under its
    /// millisecond (as one read back from this text is) would then be written a millisecond early.
    static func instant(_ date: Date) -> String { date.addingTimeInterval(halfAMillisecond).formatted(instantStyle) }

    private static let halfAMillisecond: TimeInterval = 0.0005

    /// A day of the week: its English name in lowercase, `wednesday`. A word, so the file reads the same in any
    /// SQLite tool and in a backup, with no question of which day a number means. Migration `v5` lists the seven
    /// in its `CHECK`: once it has merged these never change.
    static func weekday(_ weekday: Weekday) -> String {
        switch weekday {
        case .monday: "monday"
        case .tuesday: "tuesday"
        case .wednesday: "wednesday"
        case .thursday: "thursday"
        case .friday: "friday"
        case .saturday: "saturday"
        case .sunday: "sunday"
        }
    }
}
