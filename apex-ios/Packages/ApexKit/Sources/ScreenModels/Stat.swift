/// A number or a few words with their label: a centred stat at the foot of a card, or a row of a sheet.
public nonisolated struct Stat: Equatable, Sendable {
    public let value: String
    public let label: String

    public init(value: String, label: String) {
        self.value = value
        self.label = label
    }
}
