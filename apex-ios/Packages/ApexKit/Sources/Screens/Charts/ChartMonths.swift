import ScreenModels
import SwiftUI

/// The labels under a graph's strip: each month at its place along the plot, held by its anchor, their middle 6 above
/// the graph's foot. The est. 1RM graph's and the Weight graph's (`TrendSeries.months`). Design:
/// design/export/app/exercise.dc.html, the svg's `<text y="184" font-size="10" font-weight="600">`s.
struct ChartMonths: View {
    let months: [TrendSeries.MonthLabel]
    /// The plot's width, which the labels' places are along.
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            // What the labels are placed against: the plot's top left.
            Color.clear.frame(width: width, height: TrendStyle.height)
            ForEach(months, id: \.along) { month in
                let across = width * month.along
                Text(month.text)
                    .font(Tokens.Typography.graphLabel)
                    .foregroundStyle(Tokens.Color.textMuted)
                    .fixedSize()
                    .alignmentGuide(.leading) { label in
                        switch month.anchor {
                        case .leading: -across
                        case .center: label.width / 2 - across
                        case .trailing: label.width - across
                        }
                    }
                    .alignmentGuide(.top) { label in label[VerticalAlignment.center] - TrendStyle.monthsCentre }
            }
        }
        .frame(width: width, height: TrendStyle.height, alignment: .topLeading)
    }
}
