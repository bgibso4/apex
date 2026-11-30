import Core

/// The day it is, which a test moves.
final class Today {
    var iso: String

    init(_ iso: String) {
        self.iso = iso
    }

    var day: Day {
        guard let day = Day(iso: iso) else { fatalError("\(iso) is not a day") }
        return day
    }
}
