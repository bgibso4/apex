import Training

/// What Programs needs from storage. The app's database (`Store`) is one thing that gives it; the model never
/// knows which. Nonisolated: storage is not the main actor's.
public nonisolated protocol ProgramsStorage {
    /// The run the app is on. Nil when no program has been started.
    func currentRun() throws -> ProgramRun?
}
