import Core

/// A day a Progress test names. A test's own typo stops it.
func day(_ iso: String) -> Day {
    guard let day = Day(iso: iso) else { fatalError("\(iso) is not a day") }
    return day
}
