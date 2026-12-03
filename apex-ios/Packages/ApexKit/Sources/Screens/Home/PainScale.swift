import Core
import SwiftUI
import Training

/// The check-in's neutral scale, `PainCheckIn.scale` by 1 (home-decisions turn 21b): a 6 pt track on a 44 pt touch area, a grey
/// fill to the value and a white 24 pt thumb, both only once it is touched: there is no default, and no traffic-light
/// colours. A tap or a drag anywhere on it sets the value (`Core.ScaleTap`). Under it its ends' words.
/// Design: the Home demo's check-in sheet (design/export/app/home.dc.html, `trackRef`, `painDown`, `painMove`).
struct PainScale: View {
    let value: Int?
    /// Under the ends: "0 · none", "10 · worst".
    let lowEnd: String
    let highEnd: String
    let pick: (Int) -> Void

    private enum Metric {
        /// `height:6px` on `height:44px`, the 24 px thumb centred on the value (`left: calc(pct - 12px)`).
        static let track: CGFloat = 6
        static let thumb: CGFloat = 24
        /// The ends' labels `margin-top:6px`.
        static let labelsTop: CGFloat = 6
    }

    @State private var width: CGFloat = 0

    var body: some View {
        VStack(spacing: Metric.labelsTop) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Tokens.Color.border)
                    .frame(height: Metric.track)
                if let value {
                    let filled = width * ScaleTap.share(of: value, in: PainCheckIn.scale)
                    Capsule()
                        .fill(Tokens.Color.textSecondary)
                        .frame(width: filled, height: Metric.track)
                    Circle()
                        .fill(Tokens.Color.text)
                        .frame(width: Metric.thumb, height: Metric.thumb)
                        .offset(x: filled - Metric.thumb / 2)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
            .contentShape(.rect)
            // One element, found by `CheckInJourneyTests`: the track the finger taps.
            .accessibilityElement()
            .accessibilityIdentifier("checkIn.scale")
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { drag in
                    if let value = ScaleTap.value(at: drag.location.x, width: width, in: PainCheckIn.scale) {
                        pick(value)
                    }
                }
            )
            HStack {
                Text(lowEnd)
                Spacer()
                Text(highEnd)
            }
            .font(Tokens.Typography.body)
            .foregroundStyle(Tokens.Color.textSecondary)
        }
    }
}
