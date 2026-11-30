/// An exercise the app knows by name: what a session of a program lists, and, for a main lift, what an est. 1RM
/// belongs to. A lift, a carry, a hold and a run are all one.
public struct Exercise: Identifiable, Hashable, Sendable {
    /// The exercise's name in lowercase with hyphens. It is what the database keeps, so it stays as it is when a
    /// name changes.
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}
