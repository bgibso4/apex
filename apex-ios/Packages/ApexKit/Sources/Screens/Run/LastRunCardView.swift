import ScreenModels
import SwiftUI

/// The tab's first card: the newest run, its distance as the hero beside the last eight runs' bars, Time · Pace ·
/// Pain · After, and Log a run (run-decisions, the tab; 6a). With no run yet it says so over Log a run. When the
/// newest run is another (one kept, or the newest deleted), the run's date, hero and stats fade in over 300 ms
/// (motion u3, u4: the demo's `lrAnim`, `rvXf .3s ease`); the eyebrow and the button stay.
/// Design: design/export/app/run.dc.html (`padding:14px 16px 16px`; the hero row `margin-top:8px;gap:16px`, the line
/// under the hero `margin-top:6px`; the bars `height:44px;gap:4px`, each `width:10px;border-radius:3px`; the stats
/// `margin-top:12px;padding-top:11px;gap:14px`; the button `margin-top:16px`).
struct LastRunCardView: View {
    let lastRun: LastRun?
    let log: () -> Void

    private enum Metric {
        static let padding = EdgeInsets.card(top: 14, bottom: 16)
        static let headerToHero: CGFloat = 8
        static let heroToBars: CGFloat = 16
        static let heroToLine: CGFloat = 6
        static let bars: CGFloat = 44
        static let barGap: CGFloat = 4
        static let bar: CGFloat = 10
        static let barCorner: CGFloat = 3
        static let heroToStats: CGFloat = 12
        static let ruleToStats: CGFloat = 11
        static let stats: CGFloat = 14
        static let statsToButton: CGFloat = 16
    }

    var body: some View {
        Card(padding: Metric.padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Eyebrow(text: "Last run")
                    Spacer(minLength: 0)
                    if let lastRun {
                        Text(lastRun.date)
                            .font(Tokens.Typography.metricLabel)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .fadesIn(on: lastRun.id, by: Tokens.Motion.revealFadeIn)
                    }
                }
                if let lastRun {
                    VStack(alignment: .leading, spacing: 0) {
                        hero(lastRun)
                            .padding(.top, Metric.headerToHero)
                        stats(lastRun)
                            .padding(.top, Metric.heroToStats)
                    }
                    .fadesIn(on: lastRun.id, by: Tokens.Motion.revealFadeIn)
                } else {
                    // NEEDS BEN: the design draws no tab without a run.
                    Text("No runs yet")
                        .font(Tokens.Typography.lead)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .padding(.top, Metric.headerToHero)
                }
                Button("Log a run", action: log)
                    .buttonStyle(.primary)
                    .padding(.top, Metric.statsToButton)
            }
        }
    }

    private func hero(_ run: LastRun) -> some View {
        HStack(alignment: .bottom, spacing: Metric.heroToBars) {
            VStack(alignment: .leading, spacing: Metric.heroToLine) {
                Text("\(distance(run))\(unit(run))")
                Text(run.line)
                    .font(Tokens.Typography.statNote)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .lineLimit(1)
            }
            .fixedSize()
            HStack(alignment: .bottom, spacing: Metric.barGap) {
                ForEach(Array(run.bars.enumerated()), id: \.offset) { _, bar in
                    RoundedRectangle(cornerRadius: Metric.barCorner)
                        .fill(bar.isNewest ? Tokens.Color.accent : Tokens.Color.borderTop)
                        .frame(width: Metric.bar, height: Metric.bars * bar.height)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: Metric.bars, alignment: .bottom)
        }
    }

    private func distance(_ run: LastRun) -> Text {
        Text(run.distance)
            .font(Tokens.Typography.recordLarge)
            .tracking(Tokens.Typography.recordLargeTracking)
            .foregroundStyle(Tokens.Color.text)
    }

    private func unit(_ run: LastRun) -> Text {
        Text(" \(run.unit)")
            .font(Tokens.Typography.button)
            .foregroundStyle(Tokens.Color.textMuted)
    }

    private func stats(_ run: LastRun) -> some View {
        VStack(alignment: .leading, spacing: Metric.ruleToStats) {
            Hairline()
            HStack(spacing: Metric.stats) {
                stat("Time", run.time)
                stat("Pace", run.pace)
                stat("Pain", run.pain)
                if let after = run.after { stat("After", after) }
            }
            .font(Tokens.Typography.helper)
            .lineLimit(1)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        Text("\(Text(label).foregroundStyle(Tokens.Color.textMuted)) \(Text(value).foregroundStyle(Tokens.Color.text))")
    }
}
