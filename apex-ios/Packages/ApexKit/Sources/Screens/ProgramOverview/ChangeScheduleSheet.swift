import ScreenModels
import SwiftUI

/// Change schedule's sheet, as tall as what it holds (always seven rows): the seven day pills, Your week with each
/// day's session or Rest, the line that says when the day picked starts, and Save. Picking a day changes Your
/// week at once. Design: APEX README, Program actions and Program screens motion; overview-decisions, turns 21
/// and 22 (24a, 24c). The row's measurements and the gaps are the overview demo's
/// (design/export/app/program.dc.html); the two labels are a section apart, as the README has sections.
struct ChangeScheduleSheet: View {
    @Bindable var model: ChangeScheduleModel

    private enum Metric {
        static let pillGap: CGFloat = 6
        /// Between the two sections: the demo's 18, not the app's 24 (Ben, 2026-12-03: decisions page, card 9).
        static let sectionGap: CGFloat = 18
        static let dayColumn: CGFloat = 40
        static let dayToName: CGFloat = 12
        /// The line sits as far in from the card's edge as a section label does.
        static let noteInset: CGFloat = 2
        static let noteToSave: CGFloat = 22
    }

    var body: some View {
        SheetFrame(title: model.title, line: model.line, height: .content) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: Metric.sectionGap) {
                    section(model.pillsLabel) { pills }
                    section(model.weekLabel) { week }
                }
                Text(model.note)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .monospacedDigit()
                    .padding(.top, Tokens.Spacing.sectionLabelGap)
                    .padding(.horizontal, Metric.noteInset)
                Button(model.saveLabel, action: model.save)
                    .buttonStyle(.primary)
                    .padding(.top, Metric.noteToSave)
            }
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
    }

    private func section(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: label)
            content()
        }
    }

    private var pills: some View {
        HStack(spacing: Metric.pillGap) {
            ForEach(model.pills, id: \.weekday) { pill in
                PickPill(title: pill.letter, isPicked: pill.isChosen) { model.choose(pill.weekday) }
                    // For the journey: two days share a letter.
                    .accessibilityIdentifier("schedule.\(pill.name)")
            }
        }
    }

    private var week: some View {
        Card(padding: .cardRows) {
            VStack(spacing: 0) {
                ForEach(Array(model.rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 {
                        Hairline()
                    }
                    HStack(spacing: Metric.dayToName) {
                        Text(row.day)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                            .frame(width: Metric.dayColumn, alignment: .leading)
                        // Rest at the demo's 14/600 (card 9).
                        Text(row.name)
                            .font(row.isRest ? Tokens.Typography.restName : Tokens.Typography.cardName)
                            .foregroundStyle(row.isRest ? Tokens.Color.textDim : Tokens.Color.text)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: Tokens.Size.tapTarget)
                }
            }
        }
    }
}
