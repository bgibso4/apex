/// What the launch arguments ask for. Flags are parsed only in Debug builds; unknown flags are ignored.
public struct LaunchOptions: Sendable, Equatable {
    /// `-UITest`: the app runs under a UI test, with animations off, on a database of the tests' own. A UI test
    /// never opens the real one.
    public private(set) var isUITest = false
    /// `-FreshData`, with `-UITest`: that database is emptied before it is opened, so a journey that writes starts
    /// from nothing every time. Alone the flag does nothing: no flag empties the real database.
    public private(set) var startsFresh = false
    /// `-State <name>`: the state the app opens in. A designed state, or the device lab at one exhibit.
    public private(set) var stateName: String?
    /// `-Weight lb|kg`: the Weight setting the real app stores at launch, as Settings would. A value
    /// that is no unit is ignored.
    public private(set) var weightUnit: WeightUnit?
    /// `-Distance mi|km`: the Distance setting, as `-Weight` is.
    public private(set) var distanceUnit: DistanceUnit?
    /// `-Maxes`, with `-UITest` and `-FreshData`: the fresh database starts with an est. 1RM for each main lift, so a
    /// journey's Start asks for none (only the ask's own journey walks it). Alone, or on kept data, it does nothing.
    public private(set) var storesMaxes = false
    /// `-RunTwoDaysAgo`, with `-UITest` and `-FreshData`: the fresh database starts with one run dated two days
    /// before today and no Pain after, so Home's check-in asks about it (`CheckInJourneyTests`). Alone, or on kept
    /// data, it does nothing.
    public private(set) var logsRunTwoDaysAgo = false
    /// `-Running <program id>`, with `-UITest` and `-FreshData`: the fresh database starts with that program
    /// running from today, as Start leaves it, so a journey that only needs a running program does not walk Start
    /// (Start's own journeys do). An id that names no program starts nothing.
    public private(set) var runningProgramID: String?
    /// `-Today <yyyy-mm-dd>`, with `-UITest`: the app's clock is moved to that day (`LaunchClock`), so a journey runs
    /// on the same day whatever day it runs on. Every journey's launch passes it, a launch after a kill too.
    public private(set) var today: Day?

    public init(arguments: [String], isDebugBuild: Bool) {
        guard isDebugBuild else { return }
        isUITest = arguments.contains("-UITest")
        startsFresh = isUITest && arguments.contains("-FreshData")
        storesMaxes = startsFresh && arguments.contains("-Maxes")
        logsRunTwoDaysAgo = startsFresh && arguments.contains("-RunTwoDaysAgo")
        runningProgramID = startsFresh ? Self.value(after: "-Running", in: arguments) : nil
        today = isUITest ? Self.value(after: "-Today", in: arguments).flatMap(Day.init(iso:)) : nil
        stateName = Self.value(after: "-State", in: arguments)
        weightUnit = Self.value(after: "-Weight", in: arguments).flatMap(WeightUnit.init(rawValue:))
        distanceUnit = Self.value(after: "-Distance", in: arguments).flatMap(DistanceUnit.init(rawValue:))
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }
}
