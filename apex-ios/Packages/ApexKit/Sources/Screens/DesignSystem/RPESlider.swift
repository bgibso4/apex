import ScreenModels
import SwiftUI

/// The RPE slider: the system's, from 6 to 10 by 1, tinted accent (Ben, 2026-12-02: the lab's "liquid glass" slider,
/// `LabRPESlider`). Each stop is set as the finger reaches it. An untouched thumb sits at 6, so a touch let go there
/// without moving is `rateUntouched`. The live card's RPE row and Log a run's RPE row both draw it, each with its own
/// label and numbers around it.
struct RPESlider: View {
    let rating: Int?
    let rate: (Int) -> Void
    /// Let go without moving: the thumb, drawn at 6, rates 6 when unrated.
    let rateUntouched: () -> Void
    /// A finger on the slider, then let go (after `rateUntouched` when it did not move).
    var editingChanged: (Bool) -> Void = { _ in }

    /// The finger set a stop, so a let-go is not taken for an untouched thumb before `rating` catches up.
    @State private var moved = false

    private static let scale = LiveWorkoutModel.ratings

    var body: some View {
        Slider(
            value: Binding(
                get: { Double(rating ?? Self.scale.lowerBound) },
                set: {
                    moved = true
                    rate(Int($0.rounded()))
                }
            ),
            in: Double(Self.scale.lowerBound)...Double(Self.scale.upperBound),
            step: 1,
            onEditingChanged: { editing in
                if !editing, !moved { rateUntouched() }
                editingChanged(editing)
            }
        )
        .tint(Tokens.Color.accent)
    }
}
