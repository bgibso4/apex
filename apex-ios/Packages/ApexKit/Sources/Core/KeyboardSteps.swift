/// Where the keyboard's arrows go: the field typing is at `position` among a form's `count` fields, nil while none
/// is. The bar shows while one is; it has arrows for two fields or more, each stopping at its end.
/// Design: APEX README, "Forms and editing" › Keyboard ("previous, next, … Done"); arrows only with two fields or
/// more (lead, Ben's phone 2026-12-03).
public struct KeyboardSteps: Equatable, Sendable {
    public let position: Int?
    public let count: Int

    public init(position: Int?, count: Int) {
        self.position = position
        self.count = count
    }

    public var showsBar: Bool { position != nil }
    public var hasArrows: Bool { count > 1 }

    /// The place `offset` fields on, or nil past either end or while no field types.
    public func target(_ offset: Int) -> Int? {
        guard let position, (0..<count).contains(position + offset) else { return nil }
        return position + offset
    }
}
