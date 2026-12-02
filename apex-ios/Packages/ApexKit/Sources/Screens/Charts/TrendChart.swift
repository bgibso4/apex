import ScreenModels
import SwiftUI

/// Exercise detail's est. 1RM graph, drawn (charts decision B, 2026-12-02): the scale's three lines, the best-so-far
/// staircase with its PR dots, the smoothed est. 1RM line, the program strip, the months, and the legend under them.
/// Pressing and dragging picks a session, snapping to a PR dot within 6 pt with one subtle tap; the pick is the
/// caller's, whose readout shows it (exercise-detail-notes, "Main-lift graph"; APEX README, "Est. 1RM graph").
/// Design: design/export/app/exercise.dc.html, the graph's svg and its legend (`margin-top:10px`).
struct TrendChart: View {
    let series: TrendSeries
    @Binding var pick: TrendPick?

    private enum Metric {
        static let legendTop: CGFloat = 10
    }

    var body: some View {
        VStack(spacing: Metric.legendTop) {
            GeometryReader { proxy in
                plot(width: proxy.size.width - TrendStyle.labelColumn)
            }
            .frame(height: TrendStyle.height)
            TrendLegend(hasRecord: series.hasRecord)
        }
        .sensoryFeedback(trigger: pick) { old, new in
            guard case .records = new, new != old else { return nil }
            return TrendSeries.snapTap.feedback
        }
    }

    private func plot(width: CGFloat) -> some View {
        let map = Map(series: series, width: width)
        let marked = pick.map { series.sessions[series.marked(by: $0)] }
        let segment = pick.flatMap(series.segment)
        return ZStack(alignment: .topLeading) {
            if let segment {
                let picked = series.strip.segments[segment]
                Rectangle()
                    .fill(Tokens.Color.graphColumn)
                    .frame(width: map.x(picked.end) - map.x(picked.start), height: TrendStyle.plotHeight)
                    .offset(x: map.x(picked.start))
            }
            scale(map)
            best(map)
            line(map)
            ForEach(series.recordGroups(width: width), id: \.self) { group in
                let session = series.sessions[group[group.count - 1]]
                Circle()
                    .fill(Tokens.Color.moss)
                    .frame(width: TrendStyle.recordDot, height: TrendStyle.recordDot)
                    .position(x: map.x(session.along), y: map.y(session.best))
            }
            if let pick, let marked {
                picked(pick, session: marked, map: map)
            }
            BlockStrip(strip: series.strip, picked: segment, width: width)
                .offset(y: TrendStyle.stripTop)
            months(map)
        }
        .frame(width: width + TrendStyle.labelColumn, height: TrendStyle.height, alignment: .topLeading)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in pick = series.pick(at: drag.location.x, width: width) }
                .onEnded { _ in pick = nil })
    }

    /// The three faint lines, each labelled at the graph's right edge.
    private func scale(_ map: Map) -> some View {
        ForEach(series.scale, id: \.self) { pounds in
            Rectangle()
                .fill(Tokens.Color.border)
                .frame(width: map.width, height: TrendStyle.gridWidth)
                .offset(y: map.y(pounds) - TrendStyle.gridWidth / 2)
            Text(pounds, format: .number.precision(.fractionLength(0)).grouping(.never))
                .font(Tokens.Typography.graphLabel)
                .foregroundStyle(Tokens.Color.textMuted)
                .fixedSize()
                .frame(width: TrendStyle.labelColumn, alignment: .trailing)
                .position(x: map.width + TrendStyle.labelColumn / 2, y: map.y(pounds))
        }
    }

    /// The best so far: solid with a PR in range, else dashed.
    private func best(_ map: Map) -> some View {
        let steps = series.steps
        let path = Path { path in
            for (index, step) in steps.enumerated() {
                let point = CGPoint(x: map.x(step.along), y: map.y(step.pounds))
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: CGPoint(x: point.x, y: map.y(steps[index - 1].pounds)))
                    path.addLine(to: point)
                }
            }
        }
        let style =
            series.hasRecord
            ? StrokeStyle(lineWidth: TrendStyle.bestWidth)
            : StrokeStyle(lineWidth: TrendStyle.dashedWidth, dash: TrendStyle.dash)
        return path.stroke(Tokens.Color.textSecondary, style: style)
    }

    /// The smoothed est. 1RM, with a dot on each session while it is joined as it is.
    private func line(_ map: Map) -> some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                for (index, session) in series.sessions.enumerated() {
                    let point = CGPoint(x: map.x(session.along), y: map.y(session.line))
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
            }
            .stroke(Tokens.Color.textSoft, style: StrokeStyle(lineWidth: TrendStyle.lineWidth, lineJoin: .round))
            if series.marksSessions {
                ForEach(series.sessions.indices, id: \.self) { index in
                    let session = series.sessions[index]
                    Circle()
                        .fill(Tokens.Color.textSoft)
                        .frame(width: TrendStyle.sessionDot, height: TrendStyle.sessionDot)
                        .position(x: map.x(session.along), y: map.y(session.line))
                }
            }
        }
    }

    /// The rule and dot over what is picked: a PR's on the best line in moss, a session's on the est. 1RM line.
    private func picked(_ pick: TrendPick, session: TrendSeries.Session, map: Map) -> some View {
        let isRecord = if case .records = pick { true } else { false }
        let across = map.x(session.along)
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Tokens.Color.text)
                .opacity(isRecord ? TrendStyle.recordRuleOpacity : TrendStyle.sessionRuleOpacity)
                .frame(width: TrendStyle.ruleWidth, height: TrendStyle.plotHeight)
                .offset(x: across - TrendStyle.ruleWidth / 2)
            Circle()
                .fill(isRecord ? Tokens.Color.moss : Tokens.Color.text)
                .frame(width: TrendStyle.pickedDot, height: TrendStyle.pickedDot)
                .position(x: across, y: map.y(isRecord ? session.best : session.line))
        }
    }

    private func months(_ map: Map) -> some View {
        ForEach(series.months, id: \.text) { month in
            let across = map.x(month.along)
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
                .alignmentGuide(.top) { label in label[VerticalAlignment.center] - Self.monthsCentre }
        }
    }

    private static let monthsCentre = TrendStyle.height - TrendStyle.monthsDrop

    /// Places along the period and pounds to points in the plot.
    private struct Map {
        let series: TrendSeries
        let width: CGFloat

        func x(_ along: Double) -> CGFloat { width * along }

        func y(_ pounds: Double) -> CGFloat { TrendStyle.plotHeight * (1 - series.level(pounds)) }
    }
}
