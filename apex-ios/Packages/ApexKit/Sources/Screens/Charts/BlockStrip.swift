import SwiftUI

/// The thin strip under the est. 1RM graph: one rounded segment per block, aligned to the plot's dates, its name
/// only when the whole word fits, a deload nearly blank, the picked block outlined (APEX README, "Program blocks on
/// the est. 1RM graph"). Both renderers draw this same view: it is not a chart, it only needs the plot's x of a date.
struct BlockStrip: View {
    let blocks: [TrendSeries.Block]
    let range: ClosedRange<Date>
    let picked: TrendSeries.Block.ID?
    let position: (Date) -> CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(blocks) { block in
                let minX = position(max(block.start, range.lowerBound)) + TrendStyle.segmentGap / 2
                let maxX = position(min(block.end, range.upperBound)) - TrendStyle.segmentGap / 2
                segment(block)
                    .frame(width: max(maxX - minX, 0), height: TrendStyle.stripHeight)
                    .offset(x: minX)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: TrendStyle.stripHeight, alignment: .topLeading)
    }

    private func segment(_ block: TrendSeries.Block) -> some View {
        let shape = RoundedRectangle(cornerRadius: TrendStyle.segmentRadius)
        return
            shape
            .fill(block.isDeload ? Tokens.Color.border : Tokens.Color.borderTop)
            .overlay {
                ViewThatFits {
                    Text(block.isDeload ? "" : block.program)
                        .font(Tokens.Typography.graphBlock)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .fixedSize()
                    Color.clear
                }
            }
            .overlay {
                if block.id == picked {
                    shape.stroke(Tokens.Color.textSecondary, lineWidth: TrendStyle.outlineWidth)
                }
            }
    }
}
