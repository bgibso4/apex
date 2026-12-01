import Core
import Foundation

/// How a screen writes a day. English only, as the app is.
nonisolated extension Day {
    private static let english = Locale(identifier: "en_US")

    /// "Aug 3": a day of a program on its own.
    var monthAndDay: String {
        formatted(Date.FormatStyle(locale: Self.english).month(.abbreviated).day())
    }

    /// "Thu, Aug 20": a day said in full, as the day a run was paused.
    var weekdayMonthAndDay: String { "\(weekday.short), \(monthAndDay)" }

    /// "Thursday, Aug 20": a day said in full on a day's card.
    var weekdayNameMonthAndDay: String { "\(weekday.name), \(monthAndDay)" }

    /// "Today · Thursday, Aug 20": the eyebrow of today's card, on Home and on the Workout tab.
    var todayLine: String { "Today · \(weekdayNameMonthAndDay)" }

    /// "Mon 17": the day beside a session in a week's list.
    var weekdayAndDay: String { "\(weekday.short) \(dayOfMonth)" }

    /// "17": the day in a week's strip.
    var dayOfMonth: String {
        formatted(Date.FormatStyle(locale: Self.english).day())
    }
}
