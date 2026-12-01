#if DEBUG
    /// A moment of the live workout that may tap his hand: the nine of live workout decision 2
    /// (`docs/specs/2026-11-30-live-workout-decisions.md`), in its table's order.
    public nonisolated enum HapticMoment: Int, CaseIterable, Sendable {
        case finishWorkout
        case personalRecord
        case protocolTick
        case logSet
        case unlogSet
        case restAtZero
        case rpeStep
        case timedSet
        case reorder

        public var title: String {
            switch self {
            case .finishWorkout: "Finish workout"
            case .personalRecord: "A set that is a PR"
            case .protocolTick: "Ticking a protocol"
            case .logSet: "Logging a set"
            case .unlogSet: "Un-logging a set"
            case .restAtZero: "A rest reaching zero"
            case .rpeStep: "Each step of the RPE slider"
            case .timedSet: "A timed set"
            case .reorder: "Reorder"
            }
        }

        /// What the design says for it, so the proposal can be told from the others (decision 2's table; APEX
        /// README, Haptics; motion-decisions w5, w6; workout-notes, Haptics).
        public var designSays: String {
            switch self {
            case .finishWorkout: "Design: success (locked). The old app plays success."
            case .personalRecord:
                "Design: success (locked); in place of the set's tap or after it is open. None: the set's tap alone."
            case .protocolTick: "Design: selection (locked), on tick and untick. The old app plays a light tap."
            case .logSet: "Design proposes light, or selection. The old app plays medium."
            case .unlogSet: "Design proposes nothing. The old app plays a light tap."
            case .restAtZero:
                "Design proposes one firm tap, or nothing. With the app open only: a locked phone is decision 1c."
            case .rpeStep: "Design proposes selection, as the check-in slider has."
            case .timedSet:
                "Design proposes a tap on start, stop and running out, no kind named. Light is the lab's guess."
            case .reorder:
                "Design proposes a tap on pick-up and drop, no kind named. Light is the lab's guess. "
                    + "The old app plays heavy on entering Reorder."
            }
        }

        /// How many places in the workout play its tap: a timed set's start, stop and running out; Reorder's
        /// pick-up and drop; one for the rest.
        public var places: Int {
            switch self {
            case .timedSet: 3
            case .reorder: 2
            default: 1
            }
        }
    }
#endif
