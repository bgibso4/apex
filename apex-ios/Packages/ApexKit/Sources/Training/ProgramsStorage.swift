import Core

/// What Programs needs from storage. The contract is the domain's: the app's database (`Store`) implements it, and
/// a screen's model uses it without knowing what is behind it.
public protocol ProgramsStorage {
    /// The run the app is on: the one that has not ended. Nil when no program is active.
    func currentRun() throws -> ProgramRun?

    /// Starts a run of the program on `day`, which becomes the run the app is on. The run it was on until then
    /// ends that day. One change: both happen, or neither.
    func startRun(of programID: Program.ID, on day: Day) throws

    /// Ends the run the app is on: `day` is its last day, and no program is active after it. A run never ends
    /// before its first day: ended on an earlier one (a phone whose date went back), it ends on its first. With
    /// no run to end, nothing changes.
    func endRun(on day: Day) throws

    /// The run that ended last, whether a tap ended it or the next program starting: by its last day, and of two
    /// that ended on one day the one made later. Nil when no run has ended. It names what ended and nothing rests
    /// on it: a clock is not an order.
    func lastEndedRun() throws -> EndedRun?

    /// The est. 1RM of every lift that has one, in pounds, by the lift's id. A lift that is not there has none.
    /// Each is above nothing and under 10,000 lb: a planned weight is worked out from it.
    func estimatedMaxes() throws -> [Lift.ID: Double]
}
