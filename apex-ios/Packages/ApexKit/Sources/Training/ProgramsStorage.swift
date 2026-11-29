/// What Programs needs from storage. The contract is the domain's: the app's database (`Store`) implements it, and
/// a screen's model uses it without knowing what is behind it.
public protocol ProgramsStorage {
    /// The run the app is on. Nil when no program has been started.
    func currentRun() throws -> ProgramRun?
}
