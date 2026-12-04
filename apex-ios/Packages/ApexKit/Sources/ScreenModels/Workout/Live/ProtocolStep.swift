/// One step of a protocol's row, opened in place: its number from 1, the movement and the dose (APEX README,
/// "Warm-up and Post-workout tabs": "number, movement, dose").
public nonisolated struct ProtocolStep: Equatable, Sendable {
    public let number: Int
    public let movement: String
    public let dose: String

    public init(number: Int, movement: String, dose: String) {
        self.number = number
        self.movement = movement
        self.dose = dose
    }
}
