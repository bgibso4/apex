import ScreenModels
import SwiftUI

/// An exercise on Session detail: its name and target at the left and its RPE at the right, then a row for each set
/// logged under the column headings (session-decisions, Locked: 7b's Set · Weight · Reps, 8b's Set · value with no
/// weight; a short set's number in grey), the set that earned a PR carrying the live workout's PR tag beside its
/// value (Ben, 2026-12-01: "use our PR label that we have mid-workout. It should be on the row that earns the PR").
/// Its note, when it has one, at its foot under a hairline. Read only.
/// Design: the demo's card (`padding:14px 16px 6px`; the target's `margin-top:2px`; headings
/// `margin:12px 0 4px`; the columns `48px 1fr 104px`, or `48px 104px`, 12 apart; rows 42 high under a hairline).
struct SessionExerciseCardView: View {
    let card: SessionExerciseCard

    private enum Metric {
        static let card = EdgeInsets.card(bottom: 6)
        static let nameToTarget: CGFloat = 2
        static let headerGap: CGFloat = 10
        static let rpeGap: CGFloat = 6
        static let headingsTop: CGFloat = 12
        static let headingsBottom: CGFloat = 4
        static let columnGap: CGFloat = 12
        static let setColumn: CGFloat = 48
        static let valueColumn: CGFloat = 104
        static let row: CGFloat = 42
        /// The note's foot: `padding:10px 0 4px` under a hairline.
        static let noteTop: CGFloat = 10
        static let noteBottom: CGFloat = 4
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(alignment: .leading, spacing: 0) {
                header
                columns(
                    Eyebrow(text: "Set"),
                    card.loadHeading.map { Eyebrow(text: $0) },
                    Eyebrow(text: card.valueHeading ?? "")
                )
                .padding(.top, Metric.headingsTop)
                .padding(.bottom, Metric.headingsBottom)
                ForEach(card.rows) { row in
                    // The demo's row line is a shade under the hairline's (#1A1D22, no token): the hairline's.
                    Hairline()
                    setRow(row)
                }
                if let note = card.note {
                    Hairline()
                    SessionNoteLine(note)
                        .padding(.top, Metric.noteTop)
                        .padding(.bottom, Metric.noteBottom)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metric.headerGap) {
            VStack(alignment: .leading, spacing: 0) {
                Text(card.name)
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(Tokens.Color.text)
                Text(card.target)
                    .font(Tokens.Typography.helper)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Color.textMuted)
                    .padding(.top, Metric.nameToTarget)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: Metric.rpeGap) {
                Eyebrow(text: "RPE")
                Text(card.rpe)
                    .font(Tokens.Typography.recordValue)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Color.text)
            }
        }
    }

    private func setRow(_ row: SessionExerciseCard.Row) -> some View {
        columns(
            Text("\(row.number)").foregroundStyle(Tokens.Color.textMuted),
            row.load.map { number($0, unit: card.loadUnit, color: Tokens.Color.text) },
            HStack(spacing: RecordTag.gap) {
                number(
                    row.value, unit: card.valueUnit, color: row.isShort ? Tokens.Color.textSecondary : Tokens.Color.text
                )
                if row.isRecord { RecordTag(isShown: true) }
            }
        )
        .font(Tokens.Typography.lead)
        .monospacedDigit()
        .frame(height: Metric.row)
    }

    /// "165 lb": the number, and its unit small and grey.
    private func number(_ value: String, unit: String?, color: Color) -> Text {
        let unit = unit.map { Text(" \($0)").font(Tokens.Typography.helper).foregroundStyle(Tokens.Color.textMuted) }
        return Text("\(Text(value).foregroundStyle(color))\(unit ?? Text(verbatim: ""))")
    }

    /// Set, the load column when there is one, then the value, on the demo's grid.
    private func columns(_ set: some View, _ load: (some View)?, _ value: some View) -> some View {
        HStack(spacing: Metric.columnGap) {
            set.frame(width: Metric.setColumn, alignment: .leading)
            if let load {
                load.frame(maxWidth: .infinity, alignment: .leading)
            }
            value.frame(width: Metric.valueColumn, alignment: .leading)
            if load == nil { Spacer(minLength: 0) }
        }
    }
}
