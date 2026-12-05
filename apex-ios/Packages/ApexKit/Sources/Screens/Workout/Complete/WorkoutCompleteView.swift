import ScreenModels
import SwiftUI
import TestSupport
import UIKit

/// Workout complete, the Workout tab's screen from Finish workout to Done: the title, Session detail's top card drawn
/// as the earned card, the PRs, Added, Swapped and Skipped, then Done and View session in the flow of the page. It arrives as a short story
/// that a tap skips: the title and the card rise in, a point of light laps the card's edge, the PRs rise in one at
/// a time, then Done and View session. Finish's success haptic plays as it arrives.
/// Design: APEX README, "Workout complete" and "Workout flow"; motion-decisions w19 (Locked); workout-notes,
/// "Workout complete"; the live demo's Jump to · Workout complete (design/export/app/live.dc.html), whose
/// measurements these are.
struct WorkoutCompleteView: View {
    let complete: WorkoutComplete
    let done: () -> Void
    /// Opens the workout's Session detail.
    let viewSession: () -> Void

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
        /// From the card to a section's label (12 and `margin-top:6px`), and from the label to its card (12 less 4).
        static let cardToSection: CGFloat = 18
        static let labelToCard: CGFloat = 8
        static let rowHeight: CGFloat = 56
        static let nameToKind: CGFloat = 2
        /// Done 18 under the last card (12 and `margin-top:6px`), View session 4 under Done (12 less 8).
        static let cardToDone: CGFloat = 18
        static let doneToView: CGFloat = 4
    }

    var body: some View {
        Arrives { hasArrived in
            // Its bar holds nothing: the title starts at the bar's top, as the demo draws it under the status bar.
            TabPage(titlePlace: .barTop) {
                // 26, the demo's, not the tabs' 28 (Ben, 2026-12-03: decisions page, card 10).
                Text(Self.title)
                    .font(Tokens.Typography.completeTitle)
                    .tracking(Tokens.Typography.completeTitleTracking)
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
            // With the rest of the page, after the PRs (the demo's `sumRise` at 1.9 s).
            ForEach(sections, id: \.label) { section in
                nameSection(section.label, section.rows)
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
            Button("View session", action: viewSession)
                .buttonStyle(.secondary)
                .story(
                    Tokens.Motion.Duration.storyRestDelay + 2 * Tokens.Motion.Duration.riseStagger,
                    when: hasArrived,
                    skipped: skipped
                )
                .padding(.top, Metric.doneToView)
        }
    }

    /// Added, Swapped, then Skipped, as the demo's summary lists them; each only with rows.
    private var sections: [(label: String, rows: [WorkoutComplete.NameRow])] {
        [("Added", complete.added), ("Swapped", complete.swapped), ("Skipped", complete.skipped)]
            .filter { !$0.rows.isEmpty }
    }

    private var card: some View {
        SessionHeadingCard(heading: complete, isEarned: true)
    }

    /// PRs, with how many at the label's right; each row rises in on its own, 240 ms after the one before.
    private func records(_ hasArrived: Bool) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: "PRs", note: "\(complete.records.count)")
            RecordsCard(records: complete.records) { index, row in
                row.storyRow(index, when: hasArrived, skipped: skipped)
            }
        }
        .story(Tokens.Motion.Duration.storyRecordsDelay, when: hasArrived, skipped: skipped)
    }

    /// Added, Swapped and Skipped, each with how many at the label's right: a row an exercise, its name and a grey
    /// line under it (the demo's `addRows`, `swapRows`, `sumSkip`).
    private func nameSection(_ label: String, _ rows: [WorkoutComplete.NameRow]) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            SectionLabel(text: label, note: "\(rows.count)")
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.name) { index, row in
                        if index > 0 { Hairline() }
                        VStack(alignment: .leading, spacing: Metric.nameToKind) {
                            Text(row.name)
                                .font(Tokens.Typography.lead)
                                .foregroundStyle(Tokens.Color.text)
                            if let line = row.line {
                                Text(line)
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
}

#Preview("live.complete") {
    RootScreen(model: DesignedState.liveComplete.appModel())
}

#Preview("live.completeKilograms") {
    RootScreen(model: DesignedState.liveCompleteKilograms.appModel())
}
