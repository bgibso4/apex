import SwiftUI

/// A number in Edit session: a 40 pt field on the number pad (the decimal pad for pounds), its unit small and grey
/// at its right, ringed in the accent while it is being typed in (session-decisions, turn 9: "Fields 40px. Tapping
/// a number opens the iOS number pad (decimal for weight)"). It keeps what is typed as typed ("45.") and hands
/// each change to `write`; a change from elsewhere (a set removed above it) shows once it is not being typed in.
/// Design: the demo's field (`height:40px; radius 10; padding:0 12px`; 16/600 with no token: `lead`, 15/600; the
/// unit 12/500, `helper`; rgba(237,238,240,0.06) at rest, the accent tint and a 1.5 ring while focused).
struct SessionEditField: View {
    /// Where the keyboard bar's arrows move: an exercise, a set (0 for its RPE) and a column.
    struct Key: Hashable {
        /// A note's field: the workout's own for nil.
        static func note(_ exerciseID: String?) -> Self { Self(exercise: exerciseID ?? "", set: -1, column: 0) }

        // periphery:ignore - read through Hashable alone: what tells one field from another
        let exercise: String
        // periphery:ignore - read through Hashable alone: what tells one field from another
        let set: Int
        // periphery:ignore - read through Hashable alone: what tells one field from another
        let column: Int
    }

    let id: Key
    let value: String
    var unit: String?
    var isDecimal = false
    let focus: FocusState<Key?>.Binding
    let write: (String) -> Void

    @State private var text = ""

    private enum Metric {
        static let height: CGFloat = 40
        static let inset: CGFloat = 12
    }

    private var isFocused: Bool { focus.wrappedValue == id }

    var body: some View {
        HStack(spacing: 0) {
            TextField("", text: $text)
                .keyboardType(isDecimal ? .decimalPad : .numberPad)
                .focused(focus, equals: id)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
            if let unit {
                Text(unit)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
        }
        .padding(.horizontal, Metric.inset)
        .frame(height: Metric.height)
        .editFieldLook(isFocused: isFocused)
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = id }
        .onAppear { text = value }
        .onChange(of: value) { _, value in
            if !isFocused { text = value }
        }
        .onChange(of: text) { _, text in write(text) }
        .onChange(of: isFocused) { _, isFocused in
            if !isFocused { text = value }
        }
    }
}

extension View {
    /// An edit field's look: tonal at rest; while typed in, the accent tint ringed in the accent (the demo's
    /// rgba(237,238,240,0.06), and the accent tint with a 1.5 ring while focused).
    func editFieldLook(isFocused: Bool) -> some View {
        background(
            isFocused ? Tokens.Color.accentTint : Tokens.Color.tonalFill,
            in: RoundedRectangle(cornerRadius: Tokens.Radius.card)
        )
        .overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: Tokens.Radius.card)
                    .strokeBorder(Tokens.Color.accent, lineWidth: EditFieldRing.width)
            }
        }
    }
}

private enum EditFieldRing {
    static let width: CGFloat = 1.5
}
