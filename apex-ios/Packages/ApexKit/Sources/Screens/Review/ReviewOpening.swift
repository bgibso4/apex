import ScreenModels
import SwiftUI

/// Frame 1: "Program complete", the program's name large, its weeks and dates, and a moss bar per block as wide as
/// its share of the weeks, its name under it. A run ended early says "Ended in week 3" in grey, each bar moss only
/// over the weeks it reached, on the empty track of the weeks drawn by what is done in them (h-story-ended-early). The
/// demo's measurements: the name 12 under the eyebrow, the line 8
/// under it, the bar 22 under that, 6 tall with 3 corners, 4 apart, a name 6 under its bar.
struct ReviewOpening: View {
    let opening: ProgramReview.Opening

    private static let nameTop: CGFloat = 12
    private static let lineTop: CGFloat = 8
    private static let barsTop: CGFloat = 22
    private static let barHeight: CGFloat = 6
    private static let barCorner: CGFloat = 3
    private static let barGap: CGFloat = 4
    private static let blockNameTop: CGFloat = 6
    /// "Tap to continue" is 10 above the button's room.
    private static let tapToContinueFoot: CGFloat = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ReviewEyebrow(text: opening.eyebrow, isQuiet: opening.endedEarly)
            Text(opening.name)
                .font(Tokens.Typography.reviewName)
                .tracking(Tokens.Typography.reviewNameTracking)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Self.nameTop)
            ReviewLine(text: opening.line)
                .padding(.top, Self.lineTop)
            blocks
                .padding(.top, Self.barsTop)
        }
    }

    /// Each block as wide as its weeks' share of the bar's width.
    private var blocks: some View {
        let weeks = max(opening.blocks.map(\.weeks).reduce(0, +), 1)
        let gaps = Self.barGap * CGFloat(max(opening.blocks.count - 1, 0))
        return GeometryReader { bar in
            HStack(alignment: .top, spacing: Self.barGap) {
                ForEach(Array(opening.blocks.enumerated()), id: \.offset) { _, block in
                    VStack(spacing: Self.blockNameTop) {
                        reachedBar(block)
                        // Under its own bar or not drawn: never cut.
                        ViewThatFits {
                            Text(block.name)
                            Color.clear.frame(height: 0)
                        }
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    }
                    .frame(width: (bar.size.width - gaps) * CGFloat(block.weeks) / CGFloat(weeks))
                }
            }
        }
        .frame(height: Self.barHeight + Self.blockNameTop + Self.blockNameHeight)
    }

    /// The block's bar: moss over the share of its weeks the run reached, the empty track past it (the Home demo's
    /// `#20232A`, the border's colour, as `WeekBar.Fill.logged` draws it).
    private func reachedBar(_ block: ProgramReview.Block) -> some View {
        GeometryReader { track in
            ZStack(alignment: .leading) {
                if block.reached < block.weeks { Tokens.Color.border }
                Tokens.Color.moss
                    .frame(width: track.size.width * CGFloat(block.reached) / CGFloat(max(block.weeks, 1)))
            }
        }
        .frame(height: Self.barHeight)
        .clipShape(RoundedRectangle(cornerRadius: Self.barCorner))
    }

    /// The block's name's line: 11 pt type.
    private static let blockNameHeight: CGFloat = 14

    /// At frame 1's foot, centred, 10 above the button's room.
    static var tapToContinue: some View {
        Text("Tap to continue")
            .font(Tokens.Typography.note)
            .foregroundStyle(Tokens.Color.textMuted)
            .frame(maxWidth: .infinity)
            .padding(.bottom, tapToContinueFoot)
    }
}
