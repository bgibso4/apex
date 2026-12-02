import Foundation

/// What Ben wrote about a workout: a note on the workout itself and a note on any of its exercises (the Session
/// Detail Demo's `wnote` and `e.note`). A note of nothing but spaces is no note: setting one removes it.
public nonisolated struct WorkoutNotes: Equatable, Sendable {
    /// Each note by the exercise it is on; the key nil is the workout's own.
    public private(set) var texts: [Exercise.ID?: String] = [:]

    public init(_ texts: [Exercise.ID?: String] = [:]) {
        for (exerciseID, text) in texts { self[exerciseID] = text }
    }

    /// The note on `exerciseID`, or the workout's own for nil; empty when there is none.
    public subscript(exerciseID: Exercise.ID?) -> String {
        get { texts[exerciseID] ?? "" }
        set { texts[exerciseID] = newValue.allSatisfy(\.isWhitespace) ? nil : newValue }
    }
}
