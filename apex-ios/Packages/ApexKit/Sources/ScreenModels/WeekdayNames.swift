import Core

/// How a screen names a day of the week. English only, as the app is.
nonisolated extension Weekday {
    /// "Monday": the day said in full.
    var name: String {
        switch self {
        case .monday: "Monday"
        case .tuesday: "Tuesday"
        case .wednesday: "Wednesday"
        case .thursday: "Thursday"
        case .friday: "Friday"
        case .saturday: "Saturday"
        case .sunday: "Sunday"
        }
    }

    /// "Mon": the day beside a session in a list.
    var short: String { String(name.prefix(3)) }

    /// "M": the letter on a day tile.
    var letter: String { String(name.prefix(1)) }
}
