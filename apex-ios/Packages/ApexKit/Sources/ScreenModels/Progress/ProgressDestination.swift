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
    /// Every run that has ended, from the Past programs card's footer row.
    case pastPrograms(PastProgramsModel)
    /// A run's Program summary, from the Past programs card or a card on Past programs.
    case summary(ProgramSummaryModel)
}
