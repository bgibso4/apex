#if DEBUG
    import ScreenModels
    import SwiftUI

    /// One play of a moment's taps: a new value each time, so the same taps play again on every tap of a control.
    struct HapticShot: Equatable {
        var serial = 0
        var taps: [HapticTap] = []

        /// The next play, of `taps`.
        func next(_ taps: [HapticTap]) -> Self {
            Self(serial: serial + 1, taps: taps)
        }
    }

    extension HapticTap {
        /// The system tap through SwiftUI, the only place the lab names one.
        var feedback: SensoryFeedback {
            switch self {
            case .selection: .selection
            case .light: .impact(weight: .light)
            case .medium: .impact(weight: .medium)
            case .firm: .impact(flexibility: .rigid)
            case .heavy: .impact(weight: .heavy)
            case .success: .success
            }
        }
    }

    extension View {
        /// Plays a shot's first tap at once and its second after `HapticTrials.prFollow`, as a PR's success follows
        /// the set's own tap.
        func plays(_ shot: HapticShot) -> some View {
            modifier(PlaysShot(shot: shot))
        }
    }

    private struct PlaysShot: ViewModifier {
        let shot: HapticShot
        @State private var follow = HapticShot()

        func body(content: Content) -> some View {
            content
                .sensoryFeedback(trigger: shot) { _, shot in shot.taps.first?.feedback }
                .sensoryFeedback(trigger: follow) { _, follow in follow.taps.first?.feedback }
                .task(id: shot) {
                    guard shot.taps.count > 1 else { return }
                    // A cancelled sleep is a newer shot: it plays its own taps, and this one's second is dropped.
                    guard (try? await Task.sleep(for: .seconds(HapticTrials.prFollow))) != nil else { return }
                    follow = HapticShot(serial: shot.serial, taps: Array(shot.taps.dropFirst()))
                }
        }
    }
#endif
