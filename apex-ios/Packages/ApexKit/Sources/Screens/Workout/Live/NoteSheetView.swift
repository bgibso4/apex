import ScreenModels
import SwiftUI

/// A card's Note: the standard short sheet titled Note with the close button and the blue ✓, one field on the
/// keyboard holding the draft ("Note for Barbell Row" while empty), and the three chips under it, each adding its
/// words. Close, a swipe down or a tap outside keeps nothing; ✓ keeps the draft. Design: the live demo's Note sheet
/// (design/export/app/live.dc.html: the field `padding:12px 14px; radius 10`, the chips `height:32px; padding:0
/// 12px; 12/600; border:1px solid #2C3039`).
struct NoteSheetView: View {
    @Binding var sheet: NoteSheet
    let save: () -> Void

    @FocusState private var isTyping: Bool
    @Environment(\.takesFocusOnAppear) private var takesFocusOnAppear

    private enum Metric {
        static let fieldVertical: CGFloat = 12
        static let fieldHorizontal: CGFloat = 14
        static let chipsTop: CGFloat = 12
        static let chipGap: CGFloat = 8
        static let chipHeight: CGFloat = 32
        static let chipInset: CGFloat = 12
    }

    var body: some View {
        SheetFrame(title: "Note", line: nil, height: .content, done: save) {
            VStack(alignment: .leading, spacing: Metric.chipsTop) {
                TextField(
                    "Note",
                    text: $sheet.draft,
                    prompt: Text(sheet.placeholder).foregroundStyle(Tokens.Color.textMuted),
                    axis: .vertical
                )
                .focused($isTyping)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
                .padding(.vertical, Metric.fieldVertical)
                .padding(.horizontal, Metric.fieldHorizontal)
                .editFieldLook(isFocused: isTyping || !takesFocusOnAppear, focusFill: .tonal)
                .keyboardClearField()
                .accessibilityIdentifier("live.note.field")
                HStack(spacing: Metric.chipGap) {
                    ForEach(NoteSheet.chips, id: \.self) { chip in
                        Button(chip) { sheet.add(chip) }
                            .buttonStyle(
                                DrawnButtonStyle { label in
                                    label
                                        .font(Tokens.Typography.footnote)
                                        .foregroundStyle(Tokens.Color.textSecondary)
                                        .padding(.horizontal, Metric.chipInset)
                                        .frame(height: Metric.chipHeight)
                                        .overlay(Capsule().strokeBorder(Tokens.Color.borderTop))
                                        .frame(minHeight: Tokens.Size.tapTarget)
                                })
                    }
                }
                // A chip types into the note: tapping one keeps the keyboard up.
                .keepsTyping()
            }
            .keyboardForm($isTyping)
        }
        .onAppear { isTyping = takesFocusOnAppear }
    }
}
