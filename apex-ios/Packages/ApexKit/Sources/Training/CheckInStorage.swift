import Foundation

/// What Home's check-in needs from storage: the workout it asks about, with its answer, and a way to answer. The
/// contract is the domain's: the app's database implements it.
public protocol CheckInStorage {
    /// The latest finished workout of any run (by its start, then its id), with its run's program and its pain
    /// answer. Nil when no workout has finished.
    func latestFinishedWorkout() throws -> PainCheckIn?

    /// Keeps `pain` (0 to 10) as the answer for the finished workout `id`, rated at `moment` where Ben was (`zone`).
    /// One answer a workout: given again, it is changed in place. Throws, writing nothing, for a pain outside 0 to
    /// 10, a workout in progress or an id that is none.
    func ratePain(_ pain: Int, ofWorkout id: UUID, at moment: Date, in zone: TimeZone) throws
}
