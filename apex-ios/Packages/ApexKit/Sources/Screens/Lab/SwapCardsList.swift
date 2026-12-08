#if DEBUG
    import ScreenModels
    import SwiftUI

    /// Swap's Suggested and list as the lab's Cards draws them (`SwapListStyle.cards`, a trial until Ben picks):
    /// Suggested in a card of its own, then every exercise in cards by first letter, as Swap drew its list before #396,
    /// so nothing is mixed. A row is All exercises' (`ExerciseCardRow`); Suggested's keeps its last numbers at the
    /// right, grey when never done, over when. One tap swaps. Design: the lead's demo of 7 December, All cards
    /// (docs/decisions/2026-12-05-picks/swapdemo.html: the label, then the card, 8 apart).
    struct SwapCardsList: View {
        let picker: ExercisePicker
        let pick: (ExercisePicker.Row.ID) -> Void

        private enum Metric {
            /// A section's gap above it, as Swap's lettered cards had it before #396.
            static let sectionTop: CGFloat = 4
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                if !picker.suggested.isEmpty {
                    section("Suggested") {
                        ForEach(Array(picker.suggested.enumerated()), id: \.element.id) { place, row in
                            if place > 0 { Hairline() }
                            button(identifier: "picker.suggested.\(row.id)", id: row.id) {
                                ExerciseCardRow(name: row.name, line: row.why) { last(row) }
                            }
                        }
                    }
                }
                ForEach(picker.letterSections) { letter in
                    section(letter.letter) {
                        ForEach(Array(letter.rows.enumerated()), id: \.element.id) { place, row in
                            if place > 0 { Hairline() }
                            button(identifier: "picker.row.\(row.id)", id: row.id) { ExerciseRowView(row: row) }
                        }
                    }
                }
            }
        }

        private func section(_ label: String, @ViewBuilder rows: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                SectionLabel(text: label)
                Card(padding: .card(top: 0, bottom: 0)) {
                    VStack(spacing: 0) { rows() }
                }
            }
            .padding(.top, Metric.sectionTop)
        }

        private func button(
            identifier: String, id: ExercisePicker.Row.ID, @ViewBuilder label: () -> some View
        ) -> some View {
            Button {
                pick(id)
            } label: {
                label().contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
        }

        private func last(_ row: ExercisePicker.Suggestion) -> some View {
            VStack(alignment: .trailing, spacing: FlatPickRowMetric.nameToLine) {
                Text(row.last)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(row.when == nil ? Tokens.Color.textMuted : Tokens.Color.text)
                if let when = row.when {
                    Text(when)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
            }
        }
    }
#endif
