/// Why an exercise was swapped, as Ben picks it on the Swap sheet before the row: optional, kept with the swap. The
/// cases are the menu's, in its order, as drawn ("It hurts", where the skip sheet's is "It hurt"). Design: APEX
/// README, "Workout session, Swap"; the live demo's `REASONS` (design/export/app/live.dc.html).
public enum SwapReason: String, CaseIterable, Sendable {
    case machineBusy = "machine-busy"
    case itHurts = "it-hurts"
    case noEquipment = "no-equipment"
    case preferAnother = "prefer-another"

    /// What the menu, the sheet's pill, the card and Workout complete say.
    public var title: String {
        switch self {
        case .machineBusy: "Machine busy"
        case .itHurts: "It hurts"
        case .noEquipment: "No equipment"
        case .preferAnother: "Prefer another"
        }
    }
}
