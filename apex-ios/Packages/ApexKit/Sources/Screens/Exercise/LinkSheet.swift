import ScreenModels
import SwiftUI

/// Add link and Edit link (APEX README, "Add link", owner 2026-11-21; exercise-decisions turn 25; the demo's one sheet
/// for both): the standard short sheet, only as tall as its content, with the close button and the ✓, grey until
/// the address is a web address. One field, "Paste or type a link", with the system's Paste button inside it; under
/// it the preview row (the demo's), Edit link's always and Add link's once its field holds a web address: the tile
/// (the spinner while the page is fetched, then its picture or the link tile) and the Title, "Title" while it
/// fetches, then the page's or the one made from the address until he types his own. It opens without the keyboard;
/// a tap on a field brings the keyboard up and the sheet rides on it. Close, a swipe down or a tap outside keeps
/// nothing; ✓ keeps the link, before the fetch lands too.
/// Design: design/export/app/exercise.dc.html, the Add link sheet (the field `height:48px; border-radius:10px;
/// padding:0 6px 0 14px; gap:8px; background:rgba(237,238,240,0.06)`, its text 16, ringed in the accent while it
/// types; Paste `height:32px; padding:0 12px` 14/600 on `rgba(237,238,240,0.1)`; the preview row `gap:10px;
/// margin-top:10px`, its Title `min-height:52px; border-radius:10px; padding:8px 12px` 15/600 on two lines).
struct LinkSheet: View {
    enum Mode {
        case add
        case edit
    }

    @Bindable var model: ExerciseDetailModel
    let mode: Mode
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case address
        case title
    }

    private enum Metric {
        static let fieldHeight: CGFloat = 48
        static let fieldLeading: CGFloat = 14
        static let fieldTrailing: CGFloat = 6
        static let fieldGap: CGFloat = 8
        static let pasteHeight: CGFloat = 32
        static let ringWidth: CGFloat = 1.5
        static let rowTop: CGFloat = 10
        static let rowGap: CGFloat = 10
        static let titleHeight: CGFloat = 52
        static let titleVertical: CGFloat = 8
        static let titleHorizontal: CGFloat = 12
    }

    var body: some View {
        SheetFrame(
            title: mode == .add ? "Add link" : "Edit link",
            line: nil,
            height: .content,
            done: done,
            canBeDone: mode == .add ? model.canAddLink : model.canSaveLink
        ) {
            VStack(spacing: Metric.rowTop) {
                addressField
                if showsPreviewRow {
                    HStack(spacing: Metric.rowGap) {
                        LinkTile(
                            image: model.sheetPreview?.image,
                            isFetching: model.sheetPreview?.isFetching == true,
                            showsPlay: model.sheetPreview?.showsPlay == true)
                        titleField
                    }
                }
            }
            .keyboardForm($focus, order: showsPreviewRow ? [.address, .title] : [.address])
        }
        // The page's own alert cannot show over its sheet: a link that could not be kept is said here, and the sheet
        // stays with what was typed.
        .failureAlert(ExerciseDetailModel.writeFailureTitle, failure: $model.writeFailure)
    }

    /// Edit link's always; Add link's once its field holds a web address.
    private var showsPreviewRow: Bool { mode == .edit || model.sheetPreview != nil }

    private func done() {
        switch mode {
        case .add: model.addLink()
        case .edit: model.saveLink()
        }
    }

    /// The address: Add link's goes through `typeLink`, which takes nothing once the sheet has closed; Edit link's
    /// draft is gone once it has, so a late write changes nothing either.
    private var address: Binding<String> {
        switch mode {
        case .add:
            Binding {
                model.linkBeingAdded ?? ""
            } set: {
                model.typeLink($0)
            }
        case .edit:
            Binding {
                model.linkBeingEdited?.address ?? ""
            } set: {
                model.linkBeingEdited?.address = $0
            }
        }
    }

    /// The Title: Add link's through `typeAddLinkTitle`, Edit link's through `typeLinkTitle`, each taking nothing
    /// once its sheet has closed.
    private var title: Binding<String> {
        switch mode {
        case .add:
            Binding {
                model.addLinkTitle
            } set: {
                model.typeAddLinkTitle($0)
            }
        case .edit:
            Binding {
                model.linkBeingEdited?.title ?? ""
            } set: {
                model.typeLinkTitle($0)
            }
        }
    }

    private var addressField: some View {
        HStack(spacing: Metric.fieldGap) {
            TextField(
                "Link",
                text: address,
                prompt: Text("Paste or type a link").foregroundStyle(Tokens.Color.textMuted)
            )
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(.URL)
            .submitLabel(showsPreviewRow ? .next : .done)
            .font(Tokens.Typography.fieldEntry)
            .foregroundStyle(Tokens.Color.text)
            .focused($focus, equals: .address)
            // ExercisesJourneyTests finds it (issue 357).
            .accessibilityIdentifier("linkSheet.address")
            // Return goes on to the Title when there is one; else it keeps the link.
            .onSubmit {
                if showsPreviewRow { focus = .title } else { done() }
            }
            PasteButton(payloadType: String.self) { strings in
                if let text = strings.first { model.pasteLink(text) }
            }
            .labelStyle(.titleOnly)
            .buttonBorderShape(.capsule)
            .tint(Tokens.Color.tileLit)
            .frame(height: Metric.pasteHeight)
        }
        .padding(.leading, Metric.fieldLeading)
        .padding(.trailing, Metric.fieldTrailing)
        .frame(height: Metric.fieldHeight)
        .linkFieldLook(isTyping: focus == .address, ringWidth: Metric.ringWidth)
        .keyboardClearField(Field.address)
        // A tap on the box around the text types in it. The tap is the box's background's, under the text and
        // Paste: on the row itself it took Paste's touch, so Paste only brought up the keys (issue 357, "the paste
        // button doesnt work").
        .background {
            Color.clear
                .contentShape(.rect)
                .onTapGesture { focus = .address }
        }
    }

    private var titleField: some View {
        TextField(
            "Title",
            text: title,
            prompt: Text("Title").foregroundStyle(Tokens.Color.textMuted),
            axis: .vertical
        )
        .lineLimit(2)
        .font(Tokens.Typography.lead)
        .foregroundStyle(Tokens.Color.text)
        .focused($focus, equals: .title)
        .submitLabel(.done)
        .padding(.vertical, Metric.titleVertical)
        .padding(.horizontal, Metric.titleHorizontal)
        .frame(maxWidth: .infinity, minHeight: Metric.titleHeight, alignment: .leading)
        .linkFieldLook(isTyping: focus == .title, ringWidth: Metric.ringWidth)
        .keyboardClearField(Field.title)
        .contentShape(.rect)
        .onTapGesture { focus = .title }
    }
}

extension View {
    /// The sheet's fields: the 6% fill, ringed in the accent while typing; the fill stays (the demo's
    /// `box-shadow:inset 0 0 0 1.5px #659BC8` over `rgba(237,238,240,0.06)`).
    fileprivate func linkFieldLook(isTyping: Bool, ringWidth: CGFloat) -> some View {
        background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            .overlay {
                if isTyping {
                    RoundedRectangle(cornerRadius: Tokens.Radius.card)
                        .strokeBorder(Tokens.Color.accent, lineWidth: ringWidth)
                }
            }
    }
}
