import Core
import Foundation

/// How the Backup screens say a moment, a size and a count (Ben's pick B, 2026-12-08; the words are
/// `docs/decisions/2026-12-08-backup-screens/page.html`'s): "Today, 7:42 PM", "Yesterday, 6:10 PM",
/// "Sun, Dec 6, 7:31 PM"; "2.1 MB"; "14 copies". On the phone's clock and in its zone, both handed in.
nonisolated struct BackupWords {
    let now: Date
    let zone: TimeZone

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    /// A copy's row, its page's title, the last copy: the day, relative while it is today or yesterday, and the time.
    func moment(_ date: Date) -> String {
        "\(day(date)), \(time(date))"
    }

    /// Which day `date` is to the phone: today, yesterday, or another, written "Sun, Dec 6".
    enum Relative: Equatable {
        case today, yesterday
        case other(String)
    }

    func relative(_ date: Date) -> Relative {
        if calendar.isDate(date, inSameDayAs: now) { return .today }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return .yesterday
        }
        return .other(date.formatted(style.weekday(.abbreviated).month(.abbreviated).day()))
    }

    /// "Today", "Yesterday", or "Sun, Dec 6".
    func day(_ date: Date) -> String {
        switch relative(date) {
        case .today: "Today"
        case .yesterday: "Yesterday"
        case .other(let day): day
        }
    }

    /// The same inside a sentence: "today", "yesterday", or "Sun, Dec 6".
    func dayInASentence(_ date: Date) -> String {
        switch relative(date) {
        case .today: "today"
        case .yesterday: "yesterday"
        case .other(let day): day
        }
    }

    /// "9:38 PM", with a plain space where the system puts a narrow one, as the app writes every time.
    func time(_ date: Date) -> String {
        date.formatted(style.hour().minute()).replacing("\u{202F}", with: " ")
    }

    /// The latest workout's day in the copy page's table: "Dec 8".
    func day(_ day: Day) -> String {
        day.formatted(style.month(.abbreviated).day())
    }

    /// A copy's size in megabytes to a tenth, as the mock writes it: "2.1 MB", "2.0 MB" (the system's own drops the
    /// tenth when it is nought).
    static func size(_ bytes: Int) -> String {
        let megabytes = Double(bytes) / 1_000_000
        return megabytes.formatted(.number.precision(.fractionLength(1)).locale(.english)) + " MB"
    }

    /// "1 copy", "14 copies".
    static func count(_ count: Int, _ one: String, _ many: String) -> String {
        "\(count) \(count == 1 ? one : many)"
    }

    private var style: Date.FormatStyle {
        Date.FormatStyle(locale: .english, calendar: calendar, timeZone: zone)
    }
}
