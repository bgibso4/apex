import SwiftUI

/// The RPE row under an exercise's last set: the eyebrow RPE in the set column with the rating centred under it, at the
/// size of the weights, and a slider from 6 to 10 with five stops from there to the card's edge (6 / 8 / 10 under
/// it, an accent thumb, no default). Each stop is set as the finger reaches it; letting go with one closes the card
/// after the demo's beat. Design: APEX README, "Workout session, RPE row"; the live demo's effort row B (`ef:'b'`:
/// the rating by the label, no column at the slider's right), with the rating under the label where B puts it
/// beside it (Ben in the gym, 2026-12-01: "your thumb kind of gets in the way of the slider anyway").
struct RPERow: View {
    let rating: Int?
    /// The column widths of the set rows above it, so the slider spans the load and value columns.
    let setColumn: CGFloat
    let columnGap: CGFloat
    let rate: (Int) -> Void
    let letGo: () -> Void

    @State private var released = 0
    /// A finger on the slider: the card does not close under it.
    @GestureState private var isDragging = false

    private static let scale = 6...10

    private enum Metric {
        /// The demo's row: 44 tall, a 2 px track, 4 px stops and a 16 px thumb.
        static let height: CGFloat = 44
        static let track: CGFloat = 2
        static let stop: CGFloat = 4
        static let thumb: CGFloat = 16
        /// The rating sits just under the label, both inside the 44 pt row.
        static let labelToRating: CGFloat = 2
        /// The demo waits 450 ms after the slider is let go before the card closes (`setTimeout(…, 450)`).
        static let beat = Duration.milliseconds(450)
        /// How far a finger moves before it drags the thumb, so a scroll that starts on the row stays a scroll:
        /// the system's own slop for a scroll view's drag, about 10 pt.
        static let dragSlop: CGFloat = 10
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
                slider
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
            guard released > 0, (try? await Task.sleep(for: Metric.beat)) != nil, !isDragging else { return }
            letGo()
        }
    }

    private var slider: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let share = rating.map { CGFloat($0 - Self.scale.lowerBound) / CGFloat(Self.scale.count - 1) }
            ZStack(alignment: .leading) {
                Capsule().fill(Tokens.Color.borderTop).frame(height: Metric.track)
                Capsule().fill(Tokens.Color.accent).frame(width: width * (share ?? 0), height: Metric.track)
                ForEach(0..<Self.scale.count, id: \.self) { stop in
                    Circle().fill(Tokens.Color.textDim)
                        .frame(width: Metric.stop, height: Metric.stop)
                        .offset(x: width * CGFloat(stop) / CGFloat(Self.scale.count - 1) - Metric.stop / 2)
                }
                if let share {
                    Circle().fill(Tokens.Color.accent)
                        .frame(width: Metric.thumb, height: Metric.thumb)
                        .offset(x: width * share - Metric.thumb / 2)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            // A tap sets a stop; a drag that is more across than down moves the thumb. One mostly down is the
            // page's scroll and rates nothing.
            .onTapGesture { location in
                rate(stop(at: location.x, in: width))
                released += 1
            }
            .gesture(
                DragGesture(minimumDistance: Metric.dragSlop)
                    .updating($isDragging) { drag, dragging, _ in dragging = Self.isAcross(drag) }
                    .onChanged { drag in
                        if Self.isAcross(drag) { rate(stop(at: drag.location.x, in: width)) }
                    }
                    .onEnded { drag in
                        if Self.isAcross(drag) { released += 1 }
                    }
            )
        }
        .animation(Tokens.Motion.quick, value: rating)
    }

    private static func isAcross(_ drag: DragGesture.Value) -> Bool {
        abs(drag.translation.width) >= abs(drag.translation.height)
    }

    private func stop(at offset: CGFloat, in width: CGFloat) -> Int {
        let share = min(max(offset / max(width, 1), 0), 1)
        return Self.scale.lowerBound + Int((share * CGFloat(Self.scale.count - 1)).rounded())
    }
}
