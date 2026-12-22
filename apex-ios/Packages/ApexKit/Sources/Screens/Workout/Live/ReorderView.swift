import ScreenModels
import SwiftUI

/// ••• › Reorder, in place of the Exercises part's cards (Ben, 2026-12-22: "re-order on the screen instead of in that
/// new sheet"), the bar saying Reorder between ✕ and ✓ (`LiveWorkoutView.reorderBar`): Done, the finished slots,
/// grey with their tally and not movable, then Remaining, the rest dragged by their handles (`ReorderList`); a
/// superset is one row with its members under its name. ✕ keeps nothing; ✓ keeps the order. Design:
/// the live demo's Reorder (design/export/app/live.dc.html: rows `height:52px; radius:10px; padding:0 16px`, the
/// name 15/600, the members 12/500, a Done row's fill `rgba(237,238,240,0.03)` and its tally 13/600 moss at 75%).
struct ReorderView: View {
    let model: LiveWorkoutModel
    let draft: ReorderDraft

    private enum Metric {
        static let rowHeight: CGFloat = 52
        static let rowGap: CGFloat = 8
        static let doneFillOpacity: Double = 0.03
        static let tallyOpacity: Double = 0.75
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metric.rowGap) {
            if !draft.done.isEmpty {
                label("Done")
                ForEach(draft.done) { row in
                    HStack(spacing: Tokens.Spacing.cardGap) {
                        name(row, color: Tokens.Color.textSecondary)
                        Text(row.tally ?? "")
                            .font(Tokens.Typography.footnote)
                            .foregroundStyle(Tokens.Color.moss.opacity(Metric.tallyOpacity))
                    }
                    .padding(.horizontal, Tokens.Spacing.sectionLabelGap)
                    .frame(height: Metric.rowHeight)
                    .background(
                        Tokens.Color.text.opacity(Metric.doneFillOpacity),
                        in: .rect(cornerRadius: Tokens.Radius.nested))
                }
            }
            label("Remaining")
            ReorderList(rows: draft.remaining, lifted: model.liftRow, dropped: model.dropRow) { row in
                HStack {
                    name(row, color: Tokens.Color.text)
                    Spacer(minLength: 0)
                    if row.canBin {
                        // Sized in the label, so the whole of it takes a tap (issue 378); the button keeps its own style.
                        Button {
                            model.binRow(row.id)
                        } label: {
                            Label("Remove", systemImage: "trash")
                                .labelStyle(.iconOnly)
                                .foregroundStyle(Tokens.Color.textSecondary)
                                .frame(minWidth: Tokens.Size.tapTarget, minHeight: Tokens.Size.tapTarget)
                                .contentShape(.rect)
                        }
                        .accessibilityIdentifier("reorder.bin.\(row.id)")
                    }
                }
            }
        }
    }

    private func label(_ text: String) -> some View {
        Eyebrow(text: text)
    }

    private func name(_ row: ReorderDraft.Row, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(row.name)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(color)
            if let members = row.members {
                Text(members)
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
