import Core
import Foundation

/// How a screen writes a day. English only, as the app is.
nonisolated extension Day {
    private static let english = Locale(identifier: "en_US")

    /// "Aug 3": a day of a program on its own.
    var monthAndDay: String {
        formatted(Date.FormatStyle(locale: Self.english).month(.abbreviated).day())
    }

    /// "Mon 17": the day beside a session in a week's list.
    var weekdayAndDay: String {
        "\(weekday.short) \(formatted(Date.FormatStyle(locale: Self.english).day()))"
    }
}
