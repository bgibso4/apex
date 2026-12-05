import ScreenModels
import SwiftUI

/// An exercise of the live workout: closed, its name and tally on one row that opens it; open, its name (a tap
/// closes it), the rest countdown at its right while one runs, the target line, and a row a set on the four fixed columns.
/// Design: the live demo's cards (design/export/app/live.dc.html); APEX README, "set rows", "set ticks".
struct ExerciseCardView: View {
    let card: ExerciseCard
    let isOpen: Bool
    /// A member of a superset: drawn inside the superset's card, its closed row with "✓ · RPE 7" and no tally.
    var isMember = false
    /// The clock at the name's right: a timed set running, or the rest this exercise started ("Rest 1:42" on a
    /// timed card). Tapping a rest skips it.
    let clock: CardClock?
    let actions: Actions
    /// In Edit sets (plan 2026-12-03-edit-sets): each set not logged shows a bin where its ring was, and Add set
    /// takes the foot's place. Nil outside it, where the card is as it always is.
    var editing: Editing?
    /// Add set at the foot above Detail · Swap · Note, outside Edit sets: a workout without a program (Ben, pick 6:
    /// "Always shown here"; its mock 4a). Nil in a program's workout, which adds sets through Edit sets.
    var addSet: (() -> Void)?

    /// What the card's taps do.
    struct Actions {
        let open: () -> Void
        /// A tap on the open card's name row (Ben in the gym, 2026-12-01).
        let close: () -> Void
        let tick: (Int) -> Void
        /// A tap on a set's weight or reps.
        let edit: (Int) -> Void
        let skipRest: () -> Void
        let rate: (Int) -> Void
        let rateUntouched: () -> Void
        let letGo: () -> Void
        /// ✓ (true) or ✕ (false) on the progression prompt.
        let answer: (Bool) -> Void
        let undoAnswer: () -> Void
        /// Detail, at the open card's foot: the exercise's Exercise detail.
        let detail: () -> Void
        /// Note, at the open card's foot, and the note it shows: the Note sheet.
        let note: () -> Void
        /// Swap or Undo swap, the foot's middle pill.
        let swap: () -> Void
    }

    /// What the clock's room holds, unseen, while no clock shows: a time of the clock's own size.
    private static let noClock = "0:00"

    enum Metric {
        /// The demo's closed row: 12 above and under, at least 36 tall (`padding:12px 16px`).
        static let closed = EdgeInsets.card(top: 12, bottom: 12)
        static let closedHeight: CGFloat = 36
        /// Detail · Swap · Note: `margin-top:10px`, `gap:8px`, 34 tall.
        static let footTop: CGFloat = 10
        static let footGap: CGFloat = 8
        static let footPill: CGFloat = 34
        /// The swapped card's "for Barbell Row" under its name: `margin-top:3px`.
        static let standsForTop: CGFloat = 3
        /// The note's row above the foot: `min-height:40px`.
        static let noteLine: CGFloat = 40
        /// ✎ to the note: `gap:8px`.
        static let noteGap: CGFloat = 8
        static let tallyGap: CGFloat = 8
        /// The target line's div sets no size of its own, so its line is the page's 16 pt (`-apple-system`, 19 tall)
        /// with the 12 pt text on its baseline: the text sits 4 lower than its own line would put it, and the line
        /// ends 1 further down.
        private static let targetLineAbove: CGFloat = 4
        private static let targetLineBelow: CGFloat = 1
        /// `margin-top:5px` under the name row.
        static let nameToTarget: CGFloat = 5 + targetLineAbove
        static let targetToHeadings: CGFloat = 10 + targetLineBelow
        static let headingsBelow: CGFloat = 6
        static let rowHeight: CGFloat = 48
        static let columnGap: CGFloat = 12
        static let setColumn: CGFloat = 30
        static let loadColumn: CGFloat = 76
        /// The demo's timed card: "Rest" 7 before its time (`gap:7px`).
        static let clockLabelGap: CGFloat = 7
        /// The clock's line: the demo's `line-height:20px`, so the name row is 20 tall and the name sits at its top
        /// (`align-items:flex-start`), not on the clock's baseline.
        static let clockLine: CGFloat = 20
    }

    var body: some View {
        Card(padding: isOpen ? .card() : Metric.closed) {
            if isOpen { opened } else { closed }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("live.exercise.\(card.id)")
    }

    private var closed: some View {
        Button(action: actions.open) {
            HStack(spacing: Metric.tallyGap) {
                // The open card's size, closed too (Ben in the gym, 2026-12-01: "that name should still say the
                // same size"); the demo draws it smaller.
                Text(card.name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.textSecondary)
                Spacer(minLength: 0)
                // Ahead of the tally, arriving with the row (APEX README, "Workout session, PRs").
                if card.hasRecord { RecordTag(isShown: true) }
                Text(isMember ? card.memberTally : card.tally)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(card.isFinished ? Tokens.Color.moss : Tokens.Color.textSecondary)
            }
            .frame(minHeight: Metric.closedHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var opened: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                // The name row closes the card, as a closed one's opens it (Ben in the gym, 2026-12-01).
                Button(action: actions.close) {
                    VStack(alignment: .leading, spacing: Metric.standsForTop) {
                        HStack(spacing: Metric.footGap) {
                            Text(card.name)
                                .font(Tokens.Typography.cardName)
                                .foregroundStyle(Tokens.Color.text)
                            if card.standsFor != nil { Tag(text: "Swapped", isQuiet: true) }
                        }
                        if let standsFor = card.standsFor {
                            Text(standsFor)
                                .font(Tokens.Typography.meta)
                                .foregroundStyle(Tokens.Color.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("live.name.\(card.id)")
                // Always laid out, unseen with no clock, as the demo draws it (`opacity:{{ restOp }}`): a clock
                // that shows takes the room it always had and moves nothing under it (Ben on the phone,
                // 2026-12-01: "it shifts everything down slightly").
                Button(action: actions.skipRest) {
                    HStack(alignment: .firstTextBaseline, spacing: Metric.clockLabelGap) {
                        if let label = clock?.label { Eyebrow(text: label) }
                        Text(clock?.time ?? Self.noClock)
                            .font(Tokens.Typography.cardTitle)
                            .tracking(Tokens.Typography.cardTitleTracking)
                            .foregroundStyle(Tokens.Color.accent)
                            .frame(height: Metric.clockLine)
                    }
                }
                .buttonStyle(.plain)
                .disabled(clock?.isRest != true)
                .opacity(clock == nil ? 0 : 1)
                .animation(Tokens.Motion.quick, value: clock == nil)
                .accessibilityIdentifier("live.clock.\(card.id)")
            }
            if let line = targetLine {
                line.padding(.top, Metric.nameToTarget)
            }
            headings
                .padding(.top, Metric.targetToHeadings)
                .padding(.bottom, Metric.headingsBelow)
            Hairline()
            // Keyed so a removed set's row is the one that leaves, and slides out to the left before the rows below
            // rise into its place (the README's locked moment); clipped at the rows' own edge. The edit view's keys
            // are the sets' numbers before the edit, the card's their numbers: the column is one view per mode, so ✓
            // and ✕ swap it whole rather than re-keying rows under the animation (a kept removal's last row slid out).
            VStack(alignment: .leading, spacing: 0) {
                ForEach(card.rows.map { (key: editing?.key($0.number) ?? $0.number, row: $0) }, id: \.key) { keyed in
                    VStack(alignment: .leading, spacing: 0) {
                        setRow(keyed.row)
                        Hairline()
                    }
                    .transition(
                        .asymmetric(
                            insertion: .opacity,
                            removal: .move(edge: .leading).animation(Tokens.Motion.setSlideOut)
                        )
                    )
                }
            }
            .clipped()
            .id(editing != nil)
            .transition(.identity)
            // In Edit sets the RPE row and the progression prompt step aside (NEEDS BEN 6).
            if card.showsRating, editing == nil {
                RPERow(
                    rating: card.rating,
                    setColumn: Metric.setColumn,
                    columnGap: Metric.columnGap,
                    rate: actions.rate,
                    rateUntouched: actions.rateUntouched,
                    letGo: actions.letGo
                )
                .transition(.opacity.animation(Tokens.Motion.quick))
            }
            if card.showsRating, editing == nil, let line = card.progression {
                // Grows open under the RPE row once the exercise is rated (APEX README, "Workout flow").
                ProgressionPromptView(line: line, answer: actions.answer, undo: actions.undoAnswer)
                    .transition(.opacity.animation(Tokens.Motion.quick))
            }
            if let note = card.note { noteLine(note) }
            foot
        }
    }

    /// Ben's note, above the foot: ✎ and the note in grey on its own row; a tap opens the Note sheet on it. The
    /// last set's hairline is the demo's `border-top` above it. Design: design/export/app/live.dc.html (`hasNote`:
    /// `min-height:40px; gap:8px; 12/500; #7C7E86`, the note `#8F9098`).
    private func noteLine(_ note: String) -> some View {
        Button(action: actions.note) {
            HStack(spacing: Metric.noteGap) {
                Text("✎").foregroundStyle(Tokens.Color.textMuted)
                Text(note).foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(Tokens.Typography.helper)
            .frame(minHeight: Metric.noteLine)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("live.noteLine.\(card.id)")
    }

    /// "RPE ≤ 8 · Last 160 lb × 8 · 8 · 8 · 8 · RPE 8": the target, then what was done the last time, lighter.
    private var targetLine: Text? {
        let target = card.target.map {
            Text($0).font(Tokens.Typography.footnote).foregroundStyle(Tokens.Color.textSecondary)
        }
        let last = card.lastLine.map {
            Text($0).font(Tokens.Typography.helper).foregroundStyle(Tokens.Color.textMuted)
        }
        switch (target, last) {
        case (let target?, let last?):
            let dot = Text("  ·  ").font(Tokens.Typography.helper).foregroundStyle(Tokens.Color.textMuted)
            return Text("\(target)\(dot)\(last)")
        case (let target?, nil): return target
        case (nil, let last?): return last
        case (nil, nil): return nil
        }
    }

    private var headings: some View {
        HStack(spacing: Metric.columnGap) {
            Eyebrow(text: "Set").frame(width: Metric.setColumn, alignment: .leading)
            Eyebrow(text: card.loadHeading ?? "").frame(width: Metric.loadColumn, alignment: .leading)
            Eyebrow(text: card.valueHeading ?? "").frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(width: Tokens.Size.tapTarget, height: 1)
        }
    }

    private func setRow(_ row: ExerciseCard.Row) -> some View {
        let numbers: Color =
            switch row.look {
            case .next, .running: Tokens.Color.text
            case .logged: Tokens.Color.textSecondary
            case .available: Tokens.Color.textMuted
            }
        return HStack(spacing: Metric.columnGap) {
            Text("\(row.number)")
                .font(Tokens.Typography.setNumber)
                .foregroundStyle(
                    row.look == .next || row.look == .running ? Tokens.Color.textSecondary : Tokens.Color.textMuted
                )
                .frame(width: Metric.setColumn, alignment: .leading)
            numbersOf(row, color: numbers)
            if let editing, editing.canRemove(row.number) {
                BinButton(title: "Remove set") { editing.remove(row.number) }
                    .frame(width: Tokens.Size.tapTarget)
                    .accessibilityIdentifier("live.removeSet.\(card.id).\(row.number)")
            } else {
                SetTick(look: look(row.look), isTimed: card.isClocked) { actions.tick(row.number) }
                    .accessibilityIdentifier("live.set.\(card.id).\(row.number)")
            }
        }
        .frame(minHeight: Metric.rowHeight)
        .animation(Tokens.Motion.quick, value: row.look)
    }

    /// The load and value columns: one tap area that opens the set editor, where the card's sets have one.
    @ViewBuilder
    private func numbersOf(_ row: ExerciseCard.Row, color: Color) -> some View {
        let numbers = HStack(spacing: Metric.columnGap) {
            SetCell(text: row.load, color: color)
                .frame(width: Metric.loadColumn, alignment: .leading)
            HStack(spacing: RecordTag.gap) {
                SetCell(text: row.value, color: color)
                RecordTag(isShown: row.isRecord)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: .infinity)
        .contentShape(.rect)
        if card.editsSets {
            Button {
                actions.edit(row.number)
            } label: {
                numbers
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("live.numbers.\(card.id).\(row.number)")
        } else {
            numbers
        }
    }

    private func look(_ look: SetLook) -> SetTick.Look {
        switch look {
        case .available: .available
        case .next: .next
        case .running: .running
        case .logged: .logged
        }
    }
}
