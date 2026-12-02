import ScreenModels
import SwiftUI

/// The strip under the est. 1RM graph: a rounded segment per block (or per program, past ten blocks) in its grey, its
/// name only when the whole word fits, a deload nearly blank, a wider gap where a program starts, and the picked one
/// outlined (APEX README, "Program blocks on the est. 1RM graph"). Design: design/export/app/exercise.dc.html, the
/// svg's `<rect y="156" height="14" rx="3">`s and their `font-size="9.5" font-weight="600"` names.
struct BlockStrip: View {
    let strip: TrendStrip
    let picked: Int?
    /// The plot's width, which the strip's places are along.
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(strip.segments.indices, id: \.self) { index in
                let segment = strip.segments[index]
                let next = strip.segments.indices.contains(index + 1) ? strip.segments[index + 1] : nil
                let minX = width * segment.start + (index == 0 ? 0 : gap(before: segment) / 2)
                let maxX = width * segment.end - (next.map { gap(before: $0) / 2 } ?? 0)
                piece(segment, isPicked: index == picked)
                    .frame(width: max(maxX - minX, 0), height: TrendStyle.stripHeight)
                    .offset(x: minX)
            }
        }
        .frame(width: width, height: TrendStyle.stripHeight, alignment: .topLeading)
    }

    private func gap(before segment: TrendStrip.Segment) -> CGFloat {
        segment.opensProgram ? TrendStyle.programGap : TrendStyle.blockGap
    }

    private func piece(_ segment: TrendStrip.Segment, isPicked: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: TrendStyle.segmentRadius)
        return
            shape
            .fill(Self.fill(segment.shade))
            .overlay {
                if let name = segment.name {
                    ViewThatFits {
                        Text(name)
                            .font(Tokens.Typography.graphBlock)
                            .foregroundStyle(Tokens.Color.chartSeries)
                            .fixedSize()
                        Color.clear
                    }
                }
            }
            .overlay {
                if isPicked {
                    shape.stroke(Tokens.Color.graphOutline, lineWidth: TrendStyle.outlineWidth)
                }
            }
    }

    private static func fill(_ shade: TrendStrip.Shade) -> Color {
        switch shade {
        case .deload: Tokens.Color.graphDeload
        case .first: Tokens.Color.graphBlockLow
        case .second: Tokens.Color.graphBlockMid
        case .third: Tokens.Color.graphBlockHigh
        }
    }
}
