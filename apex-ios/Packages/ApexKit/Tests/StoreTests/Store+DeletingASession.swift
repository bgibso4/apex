import Testing
import Training

@testable import Store

extension Store {
    /// Deletes the finished workout of `sessionID` of the run the app is on, by its id, as Session detail does.
    func deleteFinished(_ sessionID: String) throws {
        try deleteWorkout(try #require(try finishedWorkouts().first { $0.place?.sessionID == sessionID }?.id))
    }
}
