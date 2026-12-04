import ScreenModels
import SwiftUI

/// Add link (APEX README, "Add link", owner 2026-11-21; exercise-decisions turn 25): the standard short sheet, only
/// as tall as its content, titled Add link with the close button and the ✓, grey until what is typed is a web
/// address (`canAddLink`). One field, "Paste or type a link", with the system's Paste button inside it. It opens
/// without the keyboard; a tap on the field brings the keyboard up and the sheet rides on it. Close, a swipe down or
/// a tap outside keeps nothing; ✓ (or return) keeps the link, titled from its address: nothing is fetched yet.
/// Design: design/export/app/exercise.dc.html, the Add link sheet (the field `height:48px; border-radius:10px;
/// padding:0 6px 0 14px; gap:8px; background:rgba(237,238,240,0.06)`, its text 16, ringed in the accent while it
/// types; Paste `height:32px; padding:0 12px` 14/600 on `rgba(237,238,240,0.1)`).
struct AddLinkSheet: View {
    @Bindable var model: ExerciseDetailModel
    @FocusState private var typing: Bool

    private enum Metric {
        static let fieldHeight: CGFloat = 48
        static let fieldLeading: CGFloat = 14
        static let fieldTrailing: CGFloat = 6
        static let fieldGap: CGFloat = 8
        static let pasteHeight: CGFloat = 32
        static let ringWidth: CGFloat = 1.5
    }

    var body: some View {
        SheetFrame(title: "Add link", line: nil, height: .content, done: model.addLink, canBeDone: model.canAddLink) {
            HStack(spacing: Metric.fieldGap) {
                TextField(
                    "Link",
                    text: Binding {
                        model.linkBeingAdded ?? ""
                    } set: {
                        model.typeLink($0)
                    },
                    prompt: Text("Paste or type a link").foregroundStyle(Tokens.Color.textMuted)
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .submitLabel(.done)
                .font(Tokens.Typography.fieldEntry)
                .foregroundStyle(Tokens.Color.text)
                .focused($typing)
                .onSubmit(model.addLink)
                PasteButton(payloadType: String.self) { strings in
                    if let text = strings.first { model.typeLink(text) }
                }
                .labelStyle(.titleOnly)
                .buttonBorderShape(.capsule)
                .tint(Tokens.Color.tileLit)
                .frame(height: Metric.pasteHeight)
            }
            .padding(.leading, Metric.fieldLeading)
            .padding(.trailing, Metric.fieldTrailing)
            .frame(height: Metric.fieldHeight)
            .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .overlay {
                if typing {
                    RoundedRectangle(cornerRadius: Tokens.Radius.card)
                        .strokeBorder(Tokens.Color.accent, lineWidth: Metric.ringWidth)
                }
            }
            .keyboardClearField()
            .contentShape(.rect)
            .onTapGesture { typing = true }
            .keyboardForm($typing)
        }
        // The page's own alert cannot show over its sheet: a link that could not be kept is said here, and the sheet
        // stays with what was typed.
        .failureAlert(ExerciseDetailModel.writeFailureTitle, failure: $model.writeFailure)
    }
}
