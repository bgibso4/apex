import SwiftUI

/// Exercise detail's est. 1RM graph, the one view the rest of the app would use: the readout over the graph, the
/// graph drawn by the renderer chosen, and the light tap when a drag snaps to a PR (APEX README, Haptics: "a subtle
/// haptic when the est. 1RM readout snaps to a PR"). The pick is the caller's, so the lab can show a drag held still.
struct TrendChart: View {
    let series: TrendSeries
    let renderer: ChartRenderer
    @Binding var pick: TrendSeries.Pick?

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
            readout
            Group {
                switch renderer {
                case .swiftCharts: SwiftTrendPlot(series: series, pick: $pick)
                case .drawn: DrawnTrendPlot(series: series, pick: $pick)
                }
            }
            .frame(height: TrendStyle.height)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pick) { old, new in new?.snapped == true && old != new }
    }

    private var readout: some View {
        let picked = pick.map { series.sessions[$0.index] }
        let index = pick?.index ?? series.sessions.count - 1
        let isRecord = pick.map { series.records.contains($0.index) } ?? false
        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow(text: "Est. 1RM")
                Text(picked.map { (isRecord ? "PR · " : "") + $0.date.formatted(Self.day) } ?? "Now")
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(series.sessions[index].value, format: .number.precision(.fractionLength(0)))
                        .font(Tokens.Typography.readout)
                        .foregroundStyle(Tokens.Color.text)
                    Text("lb").font(Tokens.Typography.meta).foregroundStyle(Tokens.Color.textSecondary)
                }
                Text(picked.map(context) ?? " ")
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                let corner = isRecord ? pick.flatMap { series.previousBest(before: $0.index) } : series.best.last
                Text(isRecord ? "Previous best" : "Best")
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .padding(.top, Tokens.Spacing.cardGap)
                Text(corner ?? 0, format: .number.precision(.fractionLength(0)))
                    .font(Tokens.Typography.statValue)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .opacity(pick == nil || isRecord ? 1 : 0)
        }
    }

    /// "Pillars · Strength · Top set 310 × 5".
    private func context(_ session: TrendSeries.Session) -> String {
        let block = series.block(containing: session.date).map { "\($0.program) · \($0.name) · " } ?? ""
        return block + "Top set \(session.topWeight) × \(session.topReps)"
    }

    private static let day = Date.FormatStyle().weekday(.abbreviated).month(.abbreviated).day()
}
