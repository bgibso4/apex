import SwiftUI

/// The training tile's bars drawn with the app's own shapes. Each bar is a slot that keeps its identity across a
/// change of range: a range with fewer bars folds the spare slots into the right edge, so 6M → 1Y moves and resizes
/// every bar instead of fading one set out and another in. The design draws never more than 45 bars (APEX README,
/// Accessory graph: "never more than 45 bars").
struct DrawnBars: View {
    let bars: WeeklyBars

    private static let slots = 45

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let count = max(bars.bars.count, 1)
            let slot = size.width / CGFloat(count)
            let width = slot * BarsChart.barShare
            ZStack(alignment: .topLeading) {
                ForEach(0..<Self.slots, id: \.self) { index in
                    let bar = index < bars.bars.count ? bars.bars[index] : nil
                    let height = bar.map { size.height * $0.value / bars.peak } ?? 0
                    let shape = RoundedRectangle(cornerRadius: BarsChart.corner)
                    shape
                        .fill(bar?.kind.fill ?? Color.clear)
                        .overlay {
                            if bar?.kind == .thisWeek {
                                shape.strokeBorder(WeeklyBars.Kind.outline, lineWidth: 1)
                            }
                        }
                        .frame(width: bar == nil ? 0 : width, height: height)
                        .offset(
                            x: bar == nil ? size.width : slot * CGFloat(index) + (slot - width) / 2,
                            y: size.height - height)
                }
                AverageLine(level: bars.average / bars.peak)
                    .stroke(Tokens.Color.textDim, style: StrokeStyle(lineWidth: 1, dash: BarsChart.averageDash))
            }
        }
    }
}
