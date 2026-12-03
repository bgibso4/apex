extension Program {
    /// Every main lift of `programs`, each once: the lifts an est. 1RM is kept for (the old app's carried over, and a
    /// UI test's `-Maxes`).
    public static func mainLiftIDs(of programs: [Program]) -> Set<Exercise.ID> {
        Set(programs.flatMap { $0.mainLifts.map(\.lift.id) })
    }
}
