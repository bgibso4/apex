/// Why an exercise was skipped, as Ben picks it on the skip sheet: optional, and it "helps the program adapt".
/// The cases are the standard menu's, in its order. Design: APEX README, "Workout session, skip sheet"; the live
/// demo's `reasons` (design/export/app/live.dc.html).
public enum SkipReason: String, CaseIterable, Sendable {
    case ranOutOfTime = "ran-out-of-time"
    case noEquipment = "no-equipment"
    case machineBusy = "machine-busy"
    case itHurt = "it-hurt"

    /// What the menu, the sheet's pill and Workout complete say.
    public var title: String {
        switch self {
        case .ranOutOfTime: "Ran out of time"
        case .noEquipment: "No equipment"
        case .machineBusy: "Machine busy"
        case .itHurt: "It hurt"
        }
    }
}
