/// A screen pushed over the Progress tab: All exercises from its card (plan 2026-12-02-all-exercises).
public nonisolated enum ProgressDestination: Hashable, Sendable {
    case allExercises(AllExercisesModel)
}
