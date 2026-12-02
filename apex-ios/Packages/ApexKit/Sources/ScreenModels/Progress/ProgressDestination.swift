/// A screen pushed over the Progress tab.
public enum ProgressDestination: Hashable {
    /// All exercises, from its card (plan 2026-12-02-all-exercises).
    case allExercises(AllExercisesModel)
    /// All exercises' Archived screen (13a), over the same model.
    case archivedExercises(AllExercisesModel)
    /// A lift's tile, and Exercise detail's Show all pages over it (nil is the page itself).
    case exercise(ExerciseDetailModel, ExerciseDetailModel.Subpage?)
    /// A session row of Exercise detail.
    case sessionDetail(SessionDetailModel)
}
