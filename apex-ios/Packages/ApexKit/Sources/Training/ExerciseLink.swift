import Foundation

/// A link Ben keeps with an exercise (Exercise detail's Resources): where it goes and what its row says.
public struct ExerciseLink: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let exerciseID: Exercise.ID
    public let address: String
    public let title: String
    /// When it was added: the links are in that order, and a removed one restored goes back in its place.
    public let added: Date

    public init(id: UUID, exerciseID: Exercise.ID, address: String, title: String, added: Date) {
        self.id = id
        self.exerciseID = exerciseID
        self.address = address
        self.title = title
        self.added = added
    }
}
