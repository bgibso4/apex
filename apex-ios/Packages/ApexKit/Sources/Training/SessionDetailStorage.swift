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
}
