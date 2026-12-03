/// The est. 1RM card's numbers while the graph is pressed, in place of Now and Best (the Exercise Detail Demo's
/// readout): "PR · Thu, Oct 15" over "370", "Previous best" over "368", and "Pillars · Peak · Top set 335 × 3".
public nonisolated struct TrendReadout: Equatable, Sendable {
    public let label: String
    public let value: String
    public let cornerLabel: String
    public let corner: String
    public let context: String

    package init(label: String, value: String, cornerLabel: String, corner: String, context: String) {
        self.label = label
        self.value = value
        self.cornerLabel = cornerLabel
        self.corner = corner
        self.context = context
    }
}
