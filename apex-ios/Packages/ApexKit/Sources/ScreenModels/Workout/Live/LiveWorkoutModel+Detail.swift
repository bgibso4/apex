import Training

extension LiveWorkoutModel {
    /// An open card's Detail: the exercise's Exercise detail (the live demo's `onDetail`). Swap and Note are not
    /// built.
    public func detail(_ id: Exercise.ID) {
        guard let exercise = session.exercises.map(\.exercise).first(where: { $0.id == id }) else { return }
        openDetail(exercise)
    }
}
