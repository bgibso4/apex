import ScreenModels
import SwiftUI

/// A run's detail sheet, opening at the large height (Ben, 2026-12-07, after the sheet recordings: "it would be nice to
/// start run as a full sheet"; run-decisions 20a drew it as tall as its content): the date as its title, the Distance |
/// Time card with Pace at its foot, Where, the pains and RPE as rows, then the Note when there is one. Its glass ••• is
/// Apple's menu: Edit run, and Delete run, which asks first with Apple's dialog and its red Delete Run. A delete that
/// fails is said over the sheet, which stays.
/// Design: design/export/app/run.dc.html, `ddOpen` (the rows' card `padding:0 14px;margin-top:12px`, a row
/// `min-height:46px`, its label 15 grey and its value 15/600 white with "/ 10" 12/500 muted; the Note's label
/// `margin:16px 2px 8px` over its box, `padding:12px 14px`, 15 white).
struct RunDetailSheet: View {
    @Bindable var model: RunModel
    let detail: RunDetail

    private enum Metric {
        static let cardToRows: CGFloat = 12
        static let rowInset: CGFloat = 14
        static let row: CGFloat = 46
        static let labelTop: CGFloat = 16
        static let labelToNote: CGFloat = 8
        static let note = EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)
        /// The note's `line-height:1.4` on 15.
        static let noteLeading: CGFloat = 6
    }

    var body: some View {
        SheetFrame(title: detail.title, line: nil) {
            menu
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                RunNumbersCard(pace: detail.pace) {
                    RunNumberCell(label: "Distance", value: detail.distance, unit: detail.unit)
                } time: {
                    RunNumberCell(label: "Time", value: detail.time)
                }
                rows.padding(.top, Metric.cardToRows)
                if let note = detail.note {
                    SectionLabel(text: "Note")
                        .padding(.top, Metric.labelTop)
                        .padding(.bottom, Metric.labelToNote)
                    Text(note)
                        .font(Tokens.Typography.lead.weight(.regular))
                        .lineSpacing(Metric.noteLeading)
                        .foregroundStyle(Tokens.Color.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Metric.note)
                        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
                }
            }
        }
        .failureAlert("Could not delete the run", failure: $model.failure)
    }

    /// ••• (the demo's menu, its icons at the right): Edit run, Delete run.
    private var menu: some View {
        SheetMenu {
            Button("Edit run", systemImage: "pencil", action: model.edit)
            Button("Delete run", systemImage: "trash", role: .destructive, action: model.askToDelete)
        }
        // Apple's dialog on the menu's button, its button in system red, as Session detail's (APEX README, Deletes).
        .confirmationDialog("Delete run?", isPresented: $model.isAskingToDelete, titleVisibility: .hidden) {
            Button("Delete Run", role: .destructive, action: model.delete)
        } message: {
            Text("The run, its pain ratings and its note are removed. This can’t be undone.")
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            row("Where", detail.place)
            Hairline(color: Tokens.Color.listLine)
            row(detail.painLabel, detail.painDuring, outOfTen: true)
            if let after = detail.painAfter {
                Hairline(color: Tokens.Color.listLine)
                row("Pain after", after, outOfTen: true)
            }
            Hairline(color: Tokens.Color.listLine)
            row("RPE", detail.rpe)
        }
        .padding(.horizontal, Metric.rowInset)
        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
    }

    private func row(_ label: String, _ value: String, outOfTen: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(Tokens.Typography.lead.weight(.regular))
                .foregroundStyle(Tokens.Color.textSecondary)
            Spacer(minLength: Tokens.Spacing.sectionLabelGap)
            Text(
                "\(value)\(Text(outOfTen ? " / 10" : "").font(Tokens.Typography.helper).foregroundStyle(Tokens.Color.textMuted))"
            )
            .font(Tokens.Typography.lead)
            .foregroundStyle(Tokens.Color.text)
            .monospacedDigit()
        }
        .frame(minHeight: Metric.row)
    }
}
