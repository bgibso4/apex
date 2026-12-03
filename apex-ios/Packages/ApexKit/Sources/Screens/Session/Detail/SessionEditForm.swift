import ScreenModels
import SwiftUI
import Training

/// Edit session, in place of the read page (session-decisions, Locked: "Edit in place"): the eyebrow and name with
/// no card, When and the line saying when it ends, the workout's note, each exercise still holding a set as fields, and the protocols
/// as circles to tick. The number pad's bar steps between the fields with ↑ and ↓ and closes it with Done (turn 9;
/// the field's name between them is dropped, as the owner allowed). Nothing is written until ✓.
/// Design: the Session Detail Demo's edit page (the heading's `margin:0 2px 2px`, the name 6 under the eyebrow;
/// Ends 12 with `margin:2px 2px 0`; Protocols' card `padding:8px 16px`, a label's `margin:8px 0 2px`, rows 50 high
/// with a 28 circle).
struct SessionEditForm: View {
    let page: SessionDetailPage
    @Binding var draft: SessionDraft
    let askToRemove: (SessionExerciseCard) -> Void

    @FocusState private var focus: SessionEditField.Key?

    private enum Metric {
        static let gap: CGFloat = 10
        static let sectionTop: CGFloat = 14
        static let labelToCard: CGFloat = 8
        static let cardToCard: CGFloat = 12
        static let headingInset: CGFloat = 2
        static let eyebrowToName: CGFloat = 6
        static let protocols = EdgeInsets.card(top: 8, bottom: 8)
        static let groupLabelTop: CGFloat = 8
        static let groupLabelBottom: CGFloat = 2
        static let protocolRow: CGFloat = 50
        static let circle: CGFloat = 28
        static let ring: CGFloat = 1.5
    }

    /// The exercises still holding a set: removing the last set of one takes its card.
    private var cards: [SessionExerciseCard] {
        page.editExercises.filter { !draft.sets(of: $0.id).isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metric.gap) {
            VStack(alignment: .leading, spacing: Metric.eyebrowToName) {
                Eyebrow(text: page.heading.eyebrow)
                Text(page.heading.title)
                    .font(Tokens.Typography.cardTitle)
                    .tracking(Tokens.Typography.cardTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
            }
            .padding(.horizontal, Metric.headingInset)
            section("When") {
                SessionWhenCard(draft: $draft)
            }
            Text(draft.ends)
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textMuted)
                .padding(.horizontal, Metric.headingInset)
            section("Note") {
                SessionNoteField(id: .note(nil), text: $draft.notes[nil], focus: $focus)
            }
            if !cards.isEmpty {
                section("Exercises", note: "Swipe a set to delete") {
                    VStack(spacing: Metric.cardToCard) {
                        ForEach(cards) { card in
                            SessionEditExerciseCard(
                                card: card, draft: $draft, focus: $focus, askToRemove: { askToRemove(card) })
                        }
                    }
                }
            }
            if !page.protocols.isEmpty {
                section("Protocols", note: "Tap to change") { protocols }
            }
        }
        .keyboardClearance(focus)
        .keyboardBar($focus, order: order, name: fieldName)
    }

    /// Every field in the order the arrows walk them: the workout's note, then each card's RPE, its sets row by
    /// row and its note.
    private var order: [SessionEditField.Key] {
        [.note(nil)]
            + cards.flatMap { card in
                let columns = [card.loadField == nil ? nil : 1, card.valueField == nil ? nil : 2].compactMap(\.self)
                let sets = draft.sets(of: card.id).indices.flatMap { index in
                    columns.map { SessionEditField.Key(exercise: card.id, set: index + 1, column: $0) }
                }
                return [SessionEditField.Key(exercise: card.id, set: 0, column: 0)] + sets + [.note(card.id)]
            }
    }

    /// The keyboard bar's name of a field: "Note", "RPE", "Set 2 · Reps".
    private func fieldName(_ key: SessionEditField.Key) -> String {
        guard key.set >= 0, let card = cards.first(where: { $0.id == key.exercise }) else {
            return "Note"
        }
        guard key.set > 0, let field = key.column == 1 ? card.loadField : card.valueField else { return "RPE" }
        let column =
            switch field {
            case .pounds: "Weight"
            case .reps: "Reps"
            case .seconds: "Time"
            case .meters: "Distance"
            }
        return "Set \(key.set) · \(column)"
    }

    private var protocols: some View {
        Card(padding: Metric.protocols) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(page.protocols, id: \.label) { group in
                    Eyebrow(text: group.label)
                        .padding(.top, Metric.groupLabelTop)
                        .padding(.bottom, Metric.groupLabelBottom)
                    ForEach(group.items, id: \.name) { item in
                        protocolRow(ProtocolTick(group.part, item.name), name: item.name)
                    }
                }
            }
        }
    }

    private func protocolRow(_ tick: ProtocolTick, name: String) -> some View {
        let isDone = draft.ticked.contains(tick)
        return Button {
            withAnimation(Tokens.Motion.quick) { draft.toggle(tick) }
        } label: {
            HStack {
                Text(name)
                    .font(Tokens.Typography.lead.weight(.regular))
                    .foregroundStyle(isDone ? Tokens.Color.text : Tokens.Color.textSecondary)
                Spacer(minLength: Tokens.Spacing.sectionLabelGap)
                ZStack {
                    if isDone {
                        Circle().fill(Tokens.Color.moss)
                        Image(systemName: "checkmark")
                            .font(Tokens.Typography.cardName)
                            .foregroundStyle(Tokens.Color.onAccent)
                    } else {
                        Circle().strokeBorder(Tokens.Color.textMuted, lineWidth: Metric.ring)
                    }
                }
                .frame(width: Metric.circle, height: Metric.circle)
            }
            .frame(height: Metric.protocolRow)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// A section's label, its note at the right as the demo writes it (not upper case), then its card.
    private func section(_ title: String, note: String? = nil, @ViewBuilder card: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metric.labelToCard) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: title)
                Spacer(minLength: Tokens.Spacing.sectionLabelGap)
                if let note {
                    Text(note)
                        .font(Tokens.Typography.blockLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
            }
            .padding(.horizontal, Metric.headingInset)
            card()
        }
        .padding(.top, Metric.sectionTop)
    }
}
