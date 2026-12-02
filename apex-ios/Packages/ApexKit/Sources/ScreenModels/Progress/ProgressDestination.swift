/// A screen pushed over the Progress tab.
public enum ProgressDestination: Hashable {
    /// A lift's tile, and Exercise detail's Show all pages over it (nil is the page itself).
    case exercise(ExerciseDetailModel, ExerciseDetailModel.Subpage?)
    /// A session row of Exercise detail.
    case sessionDetail(SessionDetailModel)
}
