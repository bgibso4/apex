/// A screen pushed over the Workout tab: History from its bar button, and a finished workout's Session detail from
/// the done card, Workout complete or a row of that History. One path, so a row's Session detail goes over its
/// History.
public nonisolated enum WorkoutDestination: Hashable, Sendable {
    case history(HistoryModel)
    case sessionDetail(SessionDetailModel)
    /// A live card's Detail, and its Show all pages over it (nil is the page itself).
    case exercise(ExerciseDetailModel, ExerciseDetailModel.Subpage?)
}
