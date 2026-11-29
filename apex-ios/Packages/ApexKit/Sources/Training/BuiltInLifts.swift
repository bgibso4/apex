/// The main lifts of the programs that come with the app. A lift two programs share is one lift: its est. 1RM is
/// kept once, by its id.
extension Lift {
    package static let backSquat = Lift(id: "back-squat", name: "Back Squat")
    package static let benchPress = Lift(id: "bench-press", name: "Bench Press")
    package static let inclineBenchPress = Lift(id: "incline-bench-press", name: "Incline Bench Press")
    package static let barbellRow = Lift(id: "barbell-row", name: "Barbell Row")
    package static let overheadPress = Lift(id: "overhead-press", name: "Overhead Press")
    package static let zercherSquat = Lift(id: "zercher-squat", name: "Zercher Squat")
    package static let romanianDeadlift = Lift(id: "romanian-deadlift", name: "Romanian Deadlift")
}
