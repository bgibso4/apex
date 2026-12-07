import ScreenModels
import SwiftUI
import Training

/// The skip sheet: Finish workout's question while an exercise has nothing logged. The standard sheet, as tall as
/// its content: the count as the title, one centred line, a row per exercise with its reason as a tonal pill
/// (`ReasonPill`), the demo's "Use <reason> for the rest", then Finish workout as the blue capsule and Keep going
/// under it. The close button and a swipe down keep going. A write that fails is said in the sheet, over which the screen's
/// own alert could not show.
/// Design: APEX README, "Workout session, skip sheet"; the live demo's Jump to · Skip sheet
/// (design/export/app/live.dc.html), whose measurements these are.
struct SkipSheetView: View {
    @Bindable var model: LiveWorkoutModel

    private static let line = "Finishing records them as skipped. A reason is optional and helps the program adapt."

    private enum Metric {
        /// The demo's rows: 14 under the line, each 56 tall (the pill: `ReasonPill`).
        static let lineToRows: CGFloat = 14
        static let rowHeight: CGFloat = 56
        /// Finish workout 18 under the rows, Keep going 2 under it.
        static let rowsToFinish: CGFloat = 18
        static let finishToKeepGoing: CGFloat = 2
    }

    var body: some View {
        let sheet = model.skipSheet
        return SheetFrame(title: sheet.title, line: nil, height: .content) {
            VStack(spacing: 0) {
                Text(Self.line)
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                VStack(spacing: 0) {
                    Hairline()
                    ForEach(sheet.rows) { row in
                        self.row(row)
                        Hairline()
                    }
                    if let offer = sheet.offer {
                        // Sized in the label, so the whole of it takes a tap (issue 378); the button keeps its own style.
                        Button(action: model.useLastReasonForTheRest) {
                            Text(offer)
                                .font(Tokens.Typography.value)
                                .foregroundStyle(Tokens.Color.accent)
                                .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget, alignment: .leading)
                                .contentShape(.rect)
                        }
                    }
                }
                .padding(.top, Metric.lineToRows)
                Button("Finish workout", action: model.confirmFinish)
                    .buttonStyle(.primaryCapsule)
                    .accessibilityIdentifier("skip.finish")
                    .padding(.top, Metric.rowsToFinish)
                Button("Keep going", action: model.keepGoing)
                    .buttonStyle(.secondary)
                    .padding(.top, Metric.finishToKeepGoing)
            }
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
    }

    private func row(_ row: SkipSheet.Row) -> some View {
        HStack(spacing: Tokens.Spacing.cardGap) {
            Text(row.name)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            ReasonPill(label: row.pill, picked: row.reason, title: \.title) { reason in
                model.skip(row.id, because: reason)
            }
        }
        .frame(minHeight: Metric.rowHeight)
    }
}
