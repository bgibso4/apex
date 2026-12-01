import ActivityKit
import ScreenModels

/// The Live Activity of a workout in progress: the lock-screen card and the Dynamic Island (issue 153). Everything
/// it shows is the glance the app hands it: the extension opens no database and reads nothing (decision 1). This
/// folder is the only place that names ActivityKit (scripts/gateways.txt).
public nonisolated struct WorkoutActivity: ActivityAttributes {
    public typealias ContentState = WorkoutGlance

    public init() {}
}
