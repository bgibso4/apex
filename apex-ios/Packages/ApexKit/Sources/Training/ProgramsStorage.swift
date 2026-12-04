import Core

/// What Programs needs from storage. The contract is the domain's: the app's database (`Store`) implements it, and
/// a screen's model uses it without knowing what is behind it.
public protocol ProgramsStorage {
    /// The run the app is on: the one that has not ended, with the times it was paused, the times the day its week
    /// opens on was chosen and the sessions its finished workouts did. Nil when no program is active.
    func currentRun() throws -> ProgramRun?

    /// Starts a run of the program on `day`, which becomes the run the app is on. The run it was on until then
    /// ends that day. One change: both happen, or neither.
    func startRun(of programID: Program.ID, on day: Day) throws

    /// Ends the run the app is on: `day` is its last day, and no program is active after it. A run never ends
    /// before its first day: ended on an earlier one (a phone whose date went back), it ends on its first. With
    /// no run to end, nothing changes.
    func endRun(on day: Day) throws

    /// Pauses the run the app is on, from `day`: until it is resumed nothing is due, and nothing past that day has
    /// a date. A pause never begins before its run's first day, nor before the day the run was last resumed:
    /// asked for an earlier day (a phone whose date went back), it begins on the later of those. With no run, or
    /// with the run already paused, nothing changes.
    func pauseRun(on day: Day) throws

    /// Resumes the run the app is on, on `day`: the pause it is in ends that day, and never before the day it
    /// began. With no run, or with the run not paused, nothing changes.
    func resumeRun(on day: Day) throws

    /// Chooses `weekday` as the day the weeks of the run the app is on open on, on `day`: from the week after the
    /// one that day is in (`ProgramRun`). A day has one choice: chosen again that day, it is the later one. A
    /// choice is never dated before its run's first day, that run's last choice or its last resume: asked for an
    /// earlier day (a phone whose date went back), it is dated the latest of those. With no run, nothing changes.
    func chooseWeekStart(_ weekday: Weekday, on day: Day) throws

    /// The run that ended last, whether a tap ended it or the next program starting: by its last day, and of two
    /// that ended on one day the one made later. Nil when no run has ended. It comes as it ran (its pauses, its
    /// chosen week days, its finished workouts) for Home to draw while no program is active; nothing else rests on
    /// which run it is: a clock is not an order.
    func lastEndedRun() throws -> EndedRun?

    /// Every run that has ended, the one `lastEndedRun()` gives first, then in the same order: Past programs.
    func endedRuns() throws -> [EndedRun]

    /// The est. 1RM of every lift that has one, in pounds, by the lift's id. A lift that is not there has none.
    /// Each is above nothing and under 10,000 lb: a planned weight is worked out from it.
    func estimatedMaxes() throws -> [Exercise.ID: Double]
}
