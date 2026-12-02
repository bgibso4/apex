/// A screen pushed over the Workout tab: History from its bar button, and a finished workout's Session detail from
/// the done card, Workout complete or a row of that History. One path, so a row's Session detail goes over its
/// History.
public enum WorkoutDestination: Hashable {
    case history(HistoryModel)
    case sessionDetail(SessionDetailModel)
}
