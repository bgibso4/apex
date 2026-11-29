/// A lift the app knows by name: what a program plans, and what an est. 1RM belongs to.
public struct Lift: Identifiable, Hashable, Sendable {
    /// The lift's name in lowercase with hyphens. It is what the database keeps, so it stays as it is when a name
    /// changes.
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}
