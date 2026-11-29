import Core

/// How a screen names a day of the week. English only, as the app is.
nonisolated extension Weekday {
    /// "Mon": the day beside a session in a list.
    var short: String {
        switch self {
        case .monday: "Mon"
        case .tuesday: "Tue"
        case .wednesday: "Wed"
        case .thursday: "Thu"
        case .friday: "Fri"
        case .saturday: "Sat"
        case .sunday: "Sun"
        }
    }

    /// "M": the letter on a day tile.
    var letter: String { String(short.prefix(1)) }
}
