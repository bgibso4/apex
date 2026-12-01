import ScreenModels
import SwiftUI
import Training

/// The skip sheet: Finish workout's question while an exercise has nothing logged. The standard sheet, as tall as
/// its content: the count as the title, one centred line, a row per exercise with its reason as a tonal pill (Add
/// reason until one is picked; the reasons in the standard menu, the chosen one ticked, and picked again it is
/// cleared), the demo's "Use <reason> for the rest", then Finish workout as the blue capsule and Keep going under it.
/// The close button and a swipe down keep going.
/// Design: APEX README, "Workout session, skip sheet"; the live demo's Jump to · Skip sheet
/// (design/export/app/live.dc.html), whose measurements these are.
struct SkipSheetView: View {
    struct Actions {
        let skip: (Exercise.ID, SkipReason) -> Void
        let useLastReason: () -> Void
        let finish: () -> Void
        let keepGoing: () -> Void
    }

    let sheet: SkipSheet
    let actions: Actions

    private static let line = "Finishing records them as skipped. A reason is optional and helps the program adapt."

    private enum Metric {
        /// The demo's rows: 14 under the line, each 56 tall, the pill 32 tall with 13 at its sides.
        static let lineToRows: CGFloat = 14
        static let rowHeight: CGFloat = 56
        static let pillHeight: CGFloat = 32
        static let pillInset: CGFloat = 13
        /// Finish workout 18 under the rows, Keep going 2 under it.
        static let rowsToFinish: CGFloat = 18
        static let finishToKeepGoing: CGFloat = 2
    }

    var body: some View {
        SheetFrame(title: sheet.title, line: nil, height: .content) {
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
                        Button(offer, action: actions.useLastReason)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.accent)
                            .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget, alignment: .leading)
                    }
                }
                .padding(.top, Metric.lineToRows)
                Button("Finish workout", action: actions.finish)
                    .buttonStyle(.primaryCapsule)
                    .accessibilityIdentifier("skip.finish")
                    .padding(.top, Metric.rowsToFinish)
                Button("Keep going", action: actions.keepGoing)
                    .buttonStyle(.secondary)
                    .padding(.top, Metric.finishToKeepGoing)
            }
        }
    }

    private func row(_ row: SkipSheet.Row) -> some View {
        HStack(spacing: Tokens.Spacing.cardGap) {
            Text(row.name)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            // Apple's own menu, never a drawn one (APEX README, Forms and editing).
            Menu {
                ForEach(SkipReason.allCases, id: \.self) { reason in
                    Button {
                        actions.skip(row.id, reason)
                    } label: {
                        if row.reason == reason {
                            Label(reason.title, systemImage: "checkmark")
                        } else {
                            Text(reason.title)
                        }
                    }
                }
            } label: {
                Text(row.pill)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(row.reason == nil ? Tokens.Color.textSecondary : Tokens.Color.text)
                    .padding(.horizontal, Metric.pillInset)
                    .frame(height: Metric.pillHeight)
                    .background(Tokens.Color.tonalFill, in: .capsule)
            }
        }
        .frame(minHeight: Metric.rowHeight)
    }
}
