/// A group of cards in Programs, under its label. With no active program there is one group and no label.
public nonisolated struct ProgramsSection: Equatable, Identifiable, Sendable {
    public let label: String?
    public let cards: [ProgramCard]
    /// How many cards the sections above this one hold: its first card's place in the whole list, from 0. The
    /// order the cards arrive in.
    public let cardsBefore: Int

    public var id: String { label ?? "" }
}
