#if DEBUG
    /// How Swap's list is drawn, a trial in the device lab until Ben picks (2026-12-07: "might actually want to check
    /// the cards like we had before for everything"; docs/decisions/2026-12-05-picks). Flat rows is what main draws;
    /// Cards draws Suggested and the list as the lettered cards Swap drew before #396. The loser is removed once he
    /// has picked. Kept on the phone by the lab (`Screens/Lab/SwapListSetting.swift`).
    public nonisolated enum SwapListStyle: String, CaseIterable, Sendable {
        case flatRows
        case cards

        /// What the app draws until the switch says otherwise.
        public static let standard = Self.flatRows

        public var title: String {
            switch self {
            case .flatRows: "Flat rows"
            case .cards: "Cards"
            }
        }
    }
#endif
