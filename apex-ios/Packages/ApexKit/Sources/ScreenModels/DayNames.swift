import Core
import Foundation
import Training

/// How a screen writes a day. English only, as the app is.
nonisolated extension Locale {
    /// The app's one language: every number and day a screen writes is written in it.
    static let english = Locale(identifier: "en_US")
}

nonisolated extension Day {

    /// "Aug 3": a day of a program on its own.
    var monthAndDay: String {
        formatted(Date.FormatStyle(locale: .english).month(.abbreviated).day())
    }

    /// "Aug": the month of the est. 1RM graph's label at the month's first day.
    var shortMonth: String {
        formatted(Date.FormatStyle(locale: .english).month(.abbreviated))
    }

    /// "Nov ’25": a month with its year, as a period's label and the est. 1RM graph's January write it.
    var monthAndYear: String {
        "\(shortMonth) ’\(formatted(Date.FormatStyle(locale: .english).year(.twoDigits)))"
    }

    /// "Thu, Aug 20": a day said in full, as the day a run was paused.
    var weekdayMonthAndDay: String { "\(weekday.short), \(monthAndDay)" }

    /// "Thursday, Aug 20": a day said in full on a day's card.
    var weekdayNameMonthAndDay: String { "\(weekday.name), \(monthAndDay)" }

    /// "Today · Thursday, Aug 20": the eyebrow of today's card, on Home and on the Workout tab.
    var todayLine: String { "Today · \(weekdayNameMonthAndDay)" }

    /// "Mon 17": the day beside a session in a week's list.
    var weekdayAndDay: String { "\(weekday.short) \(dayOfMonth)" }

    /// "2026": a year of the Rep records page's History.
    var year: String {
        formatted(Date.FormatStyle(locale: .english).year())
    }

    /// "17": the day in a week's strip.
    var dayOfMonth: String {
        formatted(Date.FormatStyle(locale: .english).day())
    }
}

nonisolated extension Month {
    /// "August 2026": Calendar's month row.
    var title: String {
        first.formatted(Date.FormatStyle(locale: .english).month(.wide).year())
    }

    /// "Nov 2025": a month of the Weight graph's readout.
    var shortTitle: String {
        first.formatted(Date.FormatStyle(locale: .english).month(.abbreviated).year())
    }
}

nonisolated extension WorkoutRecord {
    /// "7:02 AM": when it started, where he was. The done card's line and a History row on a day with two.
    var timeOfDay: String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        style.locale = .english
        return startedAt.formatted(style)
    }

    /// "6:40 PM" with a plain space, as the demos write it (the system puts a narrow one): a History row's time and
    /// Calendar's card's, on a day with two workouts.
    var timeOfDayAsWritten: String { timeOfDay.replacing("\u{202F}", with: " ") }
}
