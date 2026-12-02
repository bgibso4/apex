import SwiftUI

/// The check-in's neutral scale, 0 to 10 by 1 (home-decisions turn 21b): a 6 pt track on a 44 pt touch area, a grey
/// fill to the value and a white 24 pt thumb, both only once it is touched: there is no default, and no traffic-light
/// colours. A tap or a drag anywhere on it sets the value. Under it "0 · none" and "10 · worst".
/// Design: the Home demo's check-in sheet (design/export/app/home.dc.html, `trackRef`, `painDown`, `painMove`).
struct PainScale: View {
    let value: Int?
    let pick: (Int) -> Void

    private enum Metric {
        /// `height:6px` on `height:44px`, the 24 px thumb centred on the value (`left: calc(pct - 12px)`).
        static let track: CGFloat = 6
        static let thumb: CGFloat = 24
        /// The ends' labels `margin-top:6px`.
        static let labelsTop: CGFloat = 6
    }

    private static let steps = 10.0
    @State private var width: CGFloat = 0

    var body: some View {
        VStack(spacing: Metric.labelsTop) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Tokens.Color.border)
                    .frame(height: Metric.track)
                if let value {
                    let filled = width * CGFloat(value) / Self.steps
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
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { drag in
                    guard width > 0 else { return }
                    let share = min(1, max(0, drag.location.x / width))
                    pick(Int((share * Self.steps).rounded()))
                }
            )
            HStack {
                Text("0 · none")
                Spacer()
                Text("10 · worst")
            }
            .font(Tokens.Typography.body)
            .foregroundStyle(Tokens.Color.textSecondary)
        }
    }
}
