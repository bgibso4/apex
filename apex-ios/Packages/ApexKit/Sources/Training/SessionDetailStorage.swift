import Foundation

/// What Session detail needs from storage: one finished workout, by its id, whatever run it was done in, and the
/// ways to change it. The contract is the domain's: the app's database implements it.
public protocol SessionDetailStorage {
    /// The finished workout `id`, with its run, all it holds and the histories its PRs are judged against. Nil when
    /// there is none of that id, or it is still in progress.
    func finishedWorkout(_ id: UUID) throws -> FinishedWorkout?

    /// Removes the finished workout `id` and everything logged in it: its session is then not done, and can be
    /// done again. A workout in progress, or an id that is none, changes nothing.
    func deleteWorkout(_ id: UUID) throws

    /// Saves Edit session's changes to the finished workout `id` in one write: its start and end, its sets, ratings
    /// ticks and notes as `edit` holds them. An exercise with a set logged loses its skip reason; progression answers stay
    /// (a finished workout's prompt cannot be asked again). Throws, writing nothing, for an end before the start, a
    /// workout in progress or an id that is none.
    func saveWorkout(_ id: UUID, _ edit: SessionEdit) throws
}
