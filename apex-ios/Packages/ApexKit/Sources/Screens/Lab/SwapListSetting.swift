#if DEBUG
    import Foundation
    import ScreenModels

    /// Where the phone keeps the lab's Swap list switch (`SwapListStyle`), in `UserDefaults` under `key`, named here
    /// alone. Swap's sheet reads it and the lab's exhibit writes it through SwiftUI's `@AppStorage` (the SwiftUI
    /// exception, Debug only and a trial); a test sets it through `drawsCards`, and every `-UITest` launch sets it
    /// back to flat rows. A launch argument sets it for one launch (`-labSwapList cards`); during that launch the
    /// argument wins, so the exhibit's switch does nothing.
    public nonisolated enum SwapListSetting {
        static let key = "labSwapList"

        /// Sets the switch on Cards, or takes it away so Swap draws flat rows, as main does.
        public static func drawsCards(_ cards: Bool) {
            if cards {
                UserDefaults.standard.set(SwapListStyle.cards.rawValue, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }
#endif
