import ScreenModels
import SwiftUI
import TestSupport
import UIKit

/// Workout complete, the Workout tab's screen from Finish workout to Done: the title, Session detail's top card drawn
/// as the earned card, the PRs, Skipped, then Done and View session in the flow of the page. It arrives as a short story
/// that a tap skips: the title and the card rise in, a point of light laps the card's edge, the PRs rise in one at
/// a time, then Done and View session. Finish's success haptic plays as it arrives.
/// Design: APEX README, "Workout complete" and "Workout flow"; motion-decisions w19 (Locked); workout-notes,
/// "Workout complete"; the live demo's Jump to · Workout complete (design/export/app/live.dc.html), whose
/// measurements these are.
struct WorkoutCompleteView: View {
    let complete: WorkoutComplete
    let done: () -> Void

    /// A tap skipped the story: everything is shown at once, where it ends.
    @State private var skipped = false
    /// The story is still playing: a tap then only skips it, so one meant to skip never presses a Done not yet
    /// drawn (the review of #168). With the app's animations off it has ended from the start, as `Arrives` has
    /// arrived.
    @State private var isPlaying = UIView.areAnimationsEnabled

    private static let title = "Workout complete"
    /// From the arrival to the last rise's start, View session's: Done is then on its way in, and a tap is its.
    private static let storyLength = Tokens.Motion.Duration.storyRestDelay + 2 * Tokens.Motion.Duration.riseStagger

    private enum Metric {
        /// The demo's 12 between the page's rows and the card's 8 above it.
        static let titleToCard: CGFloat = 20
        /// The card's padding: 16 all round (`padding:16px`).
        static let card = EdgeInsets.card(top: 16, bottom: 16)
        static let eyebrowToTitle: CGFloat = 4
        static let titleToWhen: CGFloat = 6
        static let clockToWhen: CGFloat = 6
        /// The hairline over the stats, 14 under the line and 14 over the stats.
        static let whenToStats: CGFloat = 14
        static let valueToLabel: CGFloat = 4
        /// From the card to a section's label (12 and `margin-top:6px`), and from the label to its card (12 less 4).
        static let cardToSection: CGFloat = 18
        static let labelToCard: CGFloat = 8
        static let rowHeight: CGFloat = 56
        static let nameToKind: CGFloat = 2
        static let rowGap: CGFloat = 12
        /// Done 18 under the last card (12 and `margin-top:6px`), View session 4 under Done (12 less 8).
        static let cardToDone: CGFloat = 18
        static let doneToView: CGFloat = 4
    }

    var body: some View {
        Arrives { hasArrived in
            TabPage {
                Text(Self.title)
                    .font(Tokens.Typography.tabTitle)
                    .foregroundStyle(Tokens.Color.text)
                    .story(Tokens.Motion.Duration.storyTitleDelay, when: hasArrived, skipped: skipped)
            } small: {
                Text(Self.title)
                    .font(Tokens.Typography.screenTitle)
                    .foregroundStyle(Tokens.Color.text)
            } content: {
                page(hasArrived)
                    // A skip draws the page again, where the story ends, with nothing left playing.
                    .id(skipped)
            }
            .overlay {
                if isPlaying, !skipped {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { skipped = true }
                }
            }
            .task {
                // try? : the sleep throws only when the screen goes, and then nothing is left to play.
                try? await Task.sleep(for: .seconds(Self.storyLength))
                isPlaying = false
            }
            .sensoryFeedback(trigger: hasArrived) { _, arrived in
                arrived ? WorkoutMoment.finished.tap?.feedback : nil
            }
        }
    }

    private func page(_ hasArrived: Bool) -> some View {
        VStack(spacing: 0) {
            card
                .edgeLight(when: hasArrived)
                .story(
                    Tokens.Motion.Duration.storyTitleDelay + Tokens.Motion.Duration.riseStagger,
                    when: hasArrived,
                    skipped: skipped
                )
                .padding(.top, Metric.titleToCard)
            if !complete.records.isEmpty {
                records(hasArrived)
                    .padding(.top, Metric.cardToSection)
            }
            if !complete.skipped.isEmpty {
                skippedSection
                    // With the rest of the page, after the PRs (the demo's `sumRise` at 1.9 s).
                    .story(Tokens.Motion.Duration.storyRestDelay, when: hasArrived, skipped: skipped)
                    .padding(.top, Metric.cardToSection)
            }
            Button("Done", action: done)
                .buttonStyle(.primary)
                .story(
                    Tokens.Motion.Duration.storyRestDelay + Tokens.Motion.Duration.riseStagger,
                    when: hasArrived,
                    skipped: skipped
                )
                .padding(.top, Metric.cardToDone)
            // Session detail is segment 9: until then View session does nothing, as on the done card.
            Button("View session") {}
                .buttonStyle(.secondary)
                .story(
                    Tokens.Motion.Duration.storyRestDelay + 2 * Tokens.Motion.Duration.riseStagger,
                    when: hasArrived,
                    skipped: skipped
                )
                .padding(.top, Metric.doneToView)
        }
    }

    private var card: some View {
        Card(padding: Metric.card, isEarned: true) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: complete.eyebrow)
                Text(complete.title)
                    .font(Tokens.Typography.cardTitle)
                    .tracking(Tokens.Typography.cardTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
                    .padding(.top, Metric.eyebrowToTitle)
                HStack(spacing: Metric.clockToWhen) {
                    // The demo's 13 px clock, the line's own size.
                    Image(systemName: "clock")
                    Text(complete.when)
                }
                .font(Tokens.Typography.meta)
                .foregroundStyle(Tokens.Color.textSecondary)
                .padding(.top, Metric.titleToWhen)
                Hairline()
                    .padding(.vertical, Metric.whenToStats)
                HStack(spacing: 0) {
                    ForEach(complete.stats, id: \.label) { stat in
                        VStack(spacing: Metric.valueToLabel) {
                            value(of: stat)
                            Eyebrow(text: stat.label)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    /// The numbers large, the units small and grey: "1 h 23 m", "21 / 21".
    private func value(of stat: SummaryStat) -> Text {
        stat.parts.reduce(Text(verbatim: "")) { text, part in
            let next =
                switch part {
                case .number(let number):
                    Text(number).font(Tokens.Typography.statValue).foregroundStyle(Tokens.Color.text)
                case .unit(let unit):
                    Text(unit).font(Tokens.Typography.metricLabel).foregroundStyle(Tokens.Color.textSecondary)
                }
            return Text("\(text)\(next)")
        }
    }

    /// PRs, with how many at the label's right; each row rises in on its own, 240 ms after the one before.
    private func records(_ hasArrived: Bool) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: "PRs", note: "\(complete.records.count)")
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    ForEach(Array(complete.records.enumerated()), id: \.offset) { index, row in
                        if index > 0 { Hairline() }
                        record(row)
                            .storyRow(index, when: hasArrived, skipped: skipped)
                    }
                }
            }
        }
        .story(Tokens.Motion.Duration.storyRecordsDelay, when: hasArrived, skipped: skipped)
    }

    /// Skipped, with how many at the label's right: each exercise with nothing logged, and its reason under it if one
    /// was given, grey (the demo's `sumSkip`).
    private var skippedSection: some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: "Skipped", note: "\(complete.skipped.count)")
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    ForEach(Array(complete.skipped.enumerated()), id: \.element.name) { index, row in
                        if index > 0 { Hairline() }
                        VStack(alignment: .leading, spacing: Metric.nameToKind) {
                            Text(row.name)
                                .font(Tokens.Typography.lead)
                                .foregroundStyle(Tokens.Color.text)
                            if let reason = row.reason {
                                Text(reason)
                                    .font(Tokens.Typography.helper)
                                    .foregroundStyle(Tokens.Color.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: Metric.rowHeight, alignment: .leading)
                    }
                }
            }
        }
    }

    private func record(_ row: WorkoutComplete.Row) -> some View {
        HStack(spacing: Metric.rowGap) {
            VStack(alignment: .leading, spacing: Metric.nameToKind) {
                Text(row.name)
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(Tokens.Color.text)
                Text(row.kind)
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Color.moss)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(row.value)
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(Tokens.Color.text)
        }
        .frame(minHeight: Metric.rowHeight)
    }
}

#Preview("live.complete") {
    RootScreen(model: DesignedState.liveComplete.appModel())
}
