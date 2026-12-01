#if DEBUG
    /// The Haptics exhibit's trials: for each moment of the live workout, the taps to switch between and the one
    /// picked, and how many haptics the workout would add (Ben: "how many haptics we're actually adding into the
    /// app").
    public nonisolated struct HapticTrials: Sendable {
        /// Haptics the app plays today: Change schedule's Save (`ProgramOverviewScreen`, its one `sensoryFeedback`).
        public static let today = 1

        /// How long after the set's tap a PR's success follows, in seconds: as the PR tag does (motion-decisions,
        /// the PR tag: "the tag follows 150ms later").
        public static let prFollow = 0.15

        /// A set time short enough to feel it run out at a desk, in seconds.
        public static let timedSetSeconds = 5

        /// A rest short enough to feel it reach zero at a desk, in seconds.
        public static let restSeconds = 3

        /// One trial per moment, in `HapticMoment`'s order.
        private var trials: [LabTrial<HapticPick>]

        /// Every moment starts on what the design names or proposes.
        public init() {
            trials = HapticMoment.allCases.map(LabTrial.haptic(for:))
        }

        public subscript(moment: HapticMoment) -> LabTrial<HapticPick> {
            get { trials[moment.rawValue] }
            set { trials[moment.rawValue] = newValue }
        }

        /// What plays at `moment` with what is picked, in order. A PR's "tap, then success" plays the set's tap
        /// as logging a set is picked, then success after `prFollow`.
        public func taps(for moment: HapticMoment) -> [HapticTap] {
            switch self[moment].tried {
            case .none: moment == .personalRecord ? taps(for: .logSet) : []
            case .selection: [.selection]
            case .light: [.light]
            case .medium: [.medium]
            case .firm: [.firm]
            case .heavy: [.heavy]
            case .success, .successInstead: [.success]
            case .setTapThenSuccess: taps(for: .logSet) + [.success]
            }
        }

        /// The haptics the workout adds with what is picked, counted where a tap plays (`HapticMoment.places`). A
        /// PR with none of its own adds nothing: its set's tap is counted under logging a set.
        public var added: Int {
            HapticMoment.allCases.reduce(0) { count, moment in
                count + (self[moment].tried == .none ? 0 : moment.places)
            }
        }
    }
#endif
