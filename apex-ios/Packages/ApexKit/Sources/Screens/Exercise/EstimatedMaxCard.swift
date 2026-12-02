import ScreenModels
import SwiftUI

/// The est. 1RM card: the change at its right, Now and Best, the graph, and "What is est. 1RM?" opening in place
/// (exercise-detail-notes, "Main-lift graph"; turns 6b, 7a, 8a). While the graph is pressed, the numbers are its
/// readout and the line under them names program · block · top set.
/// Design: design/export/app/exercise.dc.html (`padding:14px 16px 12px`; the numbers' row `min-height:44px;
/// margin:2px 0 10px;gap:10px`, Now's value and lb `gap:5px`; the explanation's row `min-height:44px;margin:10px 0
/// -12px` over a hairline; the readout's line `font-size:11px;margin:-6px 0 10px;min-height:14px`, its text `padding:14px 0 6px`, its paragraphs 13 at `line-height:1.5`, 10 apart).
struct EstimatedMaxCard: View {
    let page: ExerciseDetailPage
    @Binding var explanationOpen: Bool
    @State private var pick: TrendPick?

    private enum Metric {
        static let padding = EdgeInsets.card(top: 14, bottom: 12)
        static let numbersTop: CGFloat = 2
        static let numbersBottom: CGFloat = 10
        static let numbers: CGFloat = 44
        static let valueToUnit: CGFloat = 5
        static let contextTop: CGFloat = -6
        static let contextBottom: CGFloat = 10
        static let context: CGFloat = 14
        static let explanationTop: CGFloat = 10
        /// The row ends on the card's foot: `margin-bottom:-12px` over its padding.
        static let explanationBottom: CGFloat = -12
        static let row: CGFloat = 44
        static let textTop: CGFloat = 14
        static let textBottom: CGFloat = 6
        static let paragraphs: CGFloat = 10
        /// 13 pt at `line-height:1.5`.
        static let lineSpacing: CGFloat = 6.5
        /// The chevron: a 12 px `M6 9l6 6 6-6`.
        static let chevron: CGFloat = 12
        /// Open, the chevron points up.
        static let chevronOpen: Double = 180
    }

    var body: some View {
        Card(padding: Metric.padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Eyebrow(text: "Est. 1RM")
                    Spacer(minLength: 0)
                    if let change = page.change {
                        Text(change.text)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(change.isGain ? Tokens.Color.moss : Tokens.Color.textSecondary)
                    }
                }
                numbers
                    .padding(.top, Metric.numbersTop)
                    .padding(.bottom, Metric.numbersBottom)
                if let trend = page.trend {
                    Text(readout(of: trend)?.context ?? "")
                        .font(Tokens.Typography.body)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: Metric.context, alignment: .leading)
                        .padding(.top, Metric.contextTop)
                        .padding(.bottom, Metric.contextBottom)
                    TrendChart(series: trend, pick: $pick)
                }
                explanation
                    .padding(.top, Metric.explanationTop)
                    .padding(.bottom, explanationOpen ? 0 : Metric.explanationBottom)
            }
        }
    }

    private func readout(of trend: TrendSeries) -> TrendReadout? { pick.map(trend.readout) }

    private var numbers: some View {
        let readout = page.trend.flatMap(readout)
        let best =
            readout.map { (label: $0.cornerLabel, value: $0.corner) } ?? page.best.map { (label: "Best", value: $0) }
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                label(readout?.label ?? "Now")
                HStack(alignment: .firstTextBaseline, spacing: Metric.valueToUnit) {
                    Text(readout?.value ?? page.now)
                        .font(Tokens.Typography.readout)
                        .tracking(Tokens.Typography.readoutTracking)
                        .foregroundStyle(Tokens.Color.text)
                    Text("lb")
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
            }
            Spacer(minLength: 0)
            if let best {
                VStack(alignment: .trailing, spacing: 0) {
                    label(best.label)
                    Text(best.value)
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
        }
        .frame(minHeight: Metric.numbers)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 0) {
            Hairline()
            Button {
                withAnimation(Tokens.Motion.smooth) { explanationOpen.toggle() }
            } label: {
                HStack {
                    Text("What is est. 1RM?")
                        .font(Tokens.Typography.field)
                        .foregroundStyle(Tokens.Color.textSoft)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(Tokens.Typography.eyebrow)
                        .frame(width: Metric.chevron, height: Metric.chevron)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .rotationEffect(.degrees(explanationOpen ? Metric.chevronOpen : 0))
                }
                .frame(minHeight: Metric.row)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if explanationOpen {
                VStack(alignment: .leading, spacing: Metric.paragraphs) {
                    paragraph(
                        Text(
                            "The most you could lift for one rep, estimated from the weight and reps of your working sets."
                        )
                    )
                    paragraph(Text("\(Self.now) \(Self.nowIs)"))
                }
                .padding(.top, Metric.textTop)
                .padding(.bottom, Metric.textBottom)
                .transition(.opacity)
            }
        }
    }

    private static var now: Text { Text("Now").font(Tokens.Typography.value).foregroundStyle(Tokens.Color.text) }
    private static let nowIs =
        "is the average of your 3 best sessions in this range. The line smooths each session, so one off day doesn't look like a drop. Green dots are new bests."

    private func paragraph(_ text: Text) -> some View {
        text
            .font(Tokens.Typography.note)
            .foregroundStyle(Tokens.Color.textSecondary)
            .lineSpacing(Metric.lineSpacing)
            .fixedSize(horizontal: false, vertical: true)
    }
}
