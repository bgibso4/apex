#if DEBUG
    import Foundation
    import ScreenModels

    /// Where the phone keeps the lab's Swap list switch (`SwapListStyle`): the one place that names its key in
    /// `UserDefaults`. Swap's sheet reads it and the lab's exhibit writes it through SwiftUI's `@AppStorage` under
    /// `key`; a launch argument sets it for one launch (`-labSwapList cards`), and a picture through `drawsCards`.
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
