import Foundation

/// One copy of the whole database in the backup's folder (issue 224, Ben's pick A, 2026-12-07). Its file name says
/// when it was made, in UTC to the millisecond, so the folder sorts by time and a new copy never takes an old one's
/// name: `apex-2026-12-07T21-30-15.123Z.sqlite`. A file not named so is not a copy, and nothing here touches it.
public nonisolated struct BackupCopy: Hashable, Sendable {
    public let name: String
    public let madeAt: Date
    public let bytes: Int

    /// Nil for a file not named as a copy: a half-moved one, something Ben put there, iCloud's placeholder.
    public init?(name: String, bytes: Int) {
        guard name.hasPrefix(Self.prefix), name.hasSuffix(Self.suffix) else { return nil }
        let stamp = name.dropFirst(Self.prefix.count).dropLast(Self.suffix.count)
        guard let madeAt = Self.stamp.date(from: String(stamp)) else { return nil }
        self.name = name
        self.madeAt = madeAt
        self.bytes = bytes
    }

    /// The name of a copy made at `moment`.
    public static func name(at moment: Date) -> String {
        prefix + stamp.string(from: moment) + suffix
    }

    private static let prefix = "apex-"
    private static let suffix = ".sqlite"
    /// Colons are not allowed in a name the Files app shows, so the time's parts are joined by hyphens.
    private static var stamp: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd'T'HH-mm-ss.SSS'Z'"
        formatter.isLenient = false
        return formatter
    }
}
