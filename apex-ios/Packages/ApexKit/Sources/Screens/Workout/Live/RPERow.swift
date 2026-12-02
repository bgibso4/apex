import ScreenModels
import SwiftUI

/// The RPE row under an exercise's last set: the eyebrow RPE in the set column with the rating centred under it, at the
/// size of the weights, and the system's slider from 6 to 10 by 1 from there to the card's edge, tinted accent, 6 / 8
/// / 10 under it (Ben, 2026-12-02: the lab's "liquid glass" slider, `LabRPESlider`, in place of the drawn one).
/// Each stop is set as the finger reaches it; letting go closes the card after the demo's beat. An untouched thumb
/// sits at 6, so a touch let go there rates 6. Design: APEX README, "Workout session, RPE row"; the live demo's effort
/// row B (`ef:'b'`), with the rating under the label where B puts it beside it (Ben in the gym, 2026-12-01: "your
/// thumb kind of gets in the way of the slider anyway").
struct RPERow: View {
    let rating: Int?
    /// The column widths of the set rows above it, so the slider spans the load and value columns.
    let setColumn: CGFloat
    let columnGap: CGFloat
    let rate: (Int) -> Void
    /// Let go without moving: the thumb, drawn at 6, rates 6 when unrated (`LiveWorkoutModel.rateUntouched`).
    let rateUntouched: () -> Void
    let letGo: () -> Void

    @State private var released = 0
    /// A finger on the slider: the card does not close under it.
    @State private var isEditing = false
    /// The finger set a stop, so a let-go is not taken for an untouched thumb before `rating` catches up.
    @State private var moved = false

    private static let scale = LiveWorkoutModel.ratings

    private enum Metric {
        /// The demo's row is 44 tall.
        static let height: CGFloat = 44
        /// The rating sits just under the label, both inside the 44 pt row.
        static let labelToRating: CGFloat = 2
        /// The demo waits 450 ms after the slider is let go before the card closes (`setTimeout(…, 450)`).
        static let beat = Duration.milliseconds(450)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: columnGap) {
                // The rating centred under the label (Ben, 2026-12-01).
                VStack(alignment: .center, spacing: Metric.labelToRating) {
                    Eyebrow(text: "RPE")
                    // A space while unrated, so the label does not move when the first stop is set.
                    Text(rating.map(String.init) ?? " ")
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.text)
                        .contentTransition(.numericText())
                }
                .fixedSize()
                .frame(width: setColumn, alignment: .leading)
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
                    onEditingChanged: editingChanged
                )
                .tint(Tokens.Color.accent)
            }
            .frame(height: Metric.height)
            HStack {
                Text("6")
                Spacer()
                Text("8")
                Spacer()
                Text("10")
            }
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
            .padding(.leading, setColumn + columnGap)
        }
        .task(id: released) {
            // A sleep that throws was cancelled by a newer let-go, which closes the card itself.
            guard released > 0, (try? await Task.sleep(for: Metric.beat)) != nil, !isEditing else { return }
            letGo()
        }
    }

    private func editingChanged(_ editing: Bool) {
        isEditing = editing
        guard !editing else { return }
        if !moved { rateUntouched() }
        released += 1
    }
}
