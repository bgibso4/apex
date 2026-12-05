import Foundation

/// The day every journey runs on, whatever day it is: `launchApp` passes it as `-Today`, which moves the app's
/// clock to it (`LaunchClock`). A journey asserts nothing that depends on the day it runs (AGENTS.md, "Where tests
/// go"): on a Saturday Ben's programs rest, so a run started that day has no session.
enum JourneyDay {
    /// Thursday 2026-08-20, the day the mocks are drawn on: both Pillars programs train on a Thursday.
    static let iso = "2026-08-20"

    /// Noon that day where the simulator is: what a journey counts days and weekdays from.
    static var noon: Date {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let noon = Calendar(identifier: .gregorian).date(
                from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
        else { fatalError("\(iso) at noon is not a moment") }
        return noon
    }
}
