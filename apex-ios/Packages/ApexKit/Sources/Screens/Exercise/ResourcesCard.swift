import ScreenModels
import SwiftUI
import Training

/// Resources (exercise turns 22a, 24a, 27b, 30a; APEX README, "Link rows"): one card, a row per link (its tile,
/// its title on up to two lines, the start of its address), then Add link, which opens a field in place with Paste
/// and ✓. A tap opens the link; press and hold opens Apple's menu, Edit link · Remove. Nothing is fetched yet, so
/// every tile is the neutral one with the link mark (NEEDS BEN). The field opens on the keyboard. The one-time line under the card goes for good once
/// the menu has been used (a default: the menu's opening cannot be seen), kept in the database.
/// Design: design/export/app/exercise.dc.html, Resources (rows `padding:10px 0;gap:12px`; the tile 84 × 52,
/// radius 6, ringed; the title 14/700, the source 12/500 3 under; Add link 44 tall, 13/600, `gap:6px`; the field
/// 44 tall, radius 10, `padding:0 6px 0 14px`, Paste 32 tall `padding:0 12px` 14/600, ✓ 44 round).
struct ResourcesCard: View {
    @Bindable var model: ExerciseDetailModel
    @Environment(\.openURL) private var openURL
    @FocusState private var typing: Bool
    /// The link's field, for the keyboard's clearance.
    private static let field = "link"
    @Environment(\.takesFocusOnAppear) private var takesFocusOnAppear

    private enum Metric {
        static let rowVertical: CGFloat = 10
        static let rowGap: CGFloat = 12
        static let tileWidth: CGFloat = 84
        static let tileHeight: CGFloat = 52
        static let linkMark: CGFloat = 18
        static let titleToSource: CGFloat = 3
        static let addHeight: CGFloat = 44
        static let addGap: CGFloat = 6
        static let fieldHeight: CGFloat = 44
        static let fieldLeading: CGFloat = 14
        static let fieldTrailing: CGFloat = 6
        static let fieldGap: CGFloat = 10
        static let pasteHeight: CGFloat = 32
        static let hintTop: CGFloat = 2
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metric.hintTop) {
            Card(padding: .card(top: 0, bottom: 0)) {
                VStack(spacing: 0) {
                    ForEach(model.links) { link in
                        if link.id != model.links.first?.id { Hairline() }
                        row(link)
                    }
                    if !model.links.isEmpty { Hairline() }
                    if model.linkBeingAdded != nil { field } else { addRow }
                }
            }
            if model.showsLinkHint {
                Text("Press and hold a link to edit or remove it.")
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
        .keyboardClearance(typing ? Self.field : nil)
        .keyboardBar($typing, name: "Link")
        .alert("Edit link", isPresented: Binding(holding: $model.linkBeingEdited)) {
            TextField("Title", text: draft(\.title))
            TextField("Address", text: draft(\.address))
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
            Button("Cancel", role: .cancel) {}
            Button("Save", action: model.saveLink).disabled(!model.canSaveLink)
        }
    }

    private func draft(_ path: WritableKeyPath<LinkDraft, String>) -> Binding<String> {
        Binding {
            model.linkBeingEdited?[keyPath: path] ?? ""
        } set: {
            model.linkBeingEdited?[keyPath: path] = $0
        }
    }

    private func row(_ link: ExerciseLink) -> some View {
        Button {
            if let url = URL(string: link.address) { openURL(url) }
        } label: {
            HStack(spacing: Metric.rowGap) {
                RoundedRectangle(cornerRadius: Tokens.Radius.nested)
                    .fill(Tokens.Color.tonalFill)
                    .strokeBorder(Tokens.Color.border)
                    .frame(width: Metric.tileWidth, height: Metric.tileHeight)
                    .overlay {
                        Image(systemName: "link")
                            .font(Tokens.Typography.cardName)
                            .frame(width: Metric.linkMark, height: Metric.linkMark)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                VStack(alignment: .leading, spacing: Metric.titleToSource) {
                    Text(link.title)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(2)
                    Text(ResourceLink.source(of: link.address))
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Metric.rowVertical)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Edit link", systemImage: "pencil") {
                model.linkMenuUsed()
                model.openEdit(link)
            }
            Button("Remove", systemImage: "trash", role: .destructive) {
                model.linkMenuUsed()
                model.remove(link)
            }
        }
    }

    private var addRow: some View {
        Button(action: model.openAddLink) {
            HStack(spacing: Metric.addGap) {
                Image(systemName: "plus")
                Text("Add link")
            }
            .font(Tokens.Typography.value)
            .foregroundStyle(Tokens.Color.textSecondary)
            .frame(maxWidth: .infinity, minHeight: Metric.addHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var field: some View {
        HStack(spacing: Metric.fieldGap) {
            HStack(spacing: Metric.addGap) {
                TextField(
                    "Link",
                    text: Binding {
                        model.linkBeingAdded ?? ""
                    } set: {
                        model.linkBeingAdded = $0
                    },
                    prompt: Text("Paste a link").foregroundStyle(Tokens.Color.textMuted)
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .font(Tokens.Typography.lead)
                .foregroundStyle(Tokens.Color.text)
                .focused($typing)
                .onSubmit(model.addLink)
                .onAppear { typing = takesFocusOnAppear }
                // Left with nothing typed, the field closes and Add link is back (a default: the demo has no way out).
                .onChange(of: typing) {
                    if !typing && (model.linkBeingAdded ?? "").isEmpty { model.cancelAddLink() }
                }
                PasteButton(payloadType: String.self) { strings in
                    if let text = strings.first { model.linkBeingAdded = text }
                }
                .labelStyle(.titleOnly)
                .buttonBorderShape(.capsule)
                .tint(Tokens.Color.tonalFill)
                .frame(height: Metric.pasteHeight)
            }
            .padding(.leading, Metric.fieldLeading)
            .padding(.trailing, Metric.fieldTrailing)
            .frame(height: Metric.fieldHeight)
            .keyboardClearField(Self.field)
            .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
            Button("Add", systemImage: "checkmark", action: model.addLink)
                .labelStyle(.iconOnly)
                .font(Tokens.Typography.cardName)
                .foregroundStyle(model.canAddLink ? Tokens.Color.onAccent : Tokens.Color.textMuted)
                .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                .glassEffect(
                    model.canAddLink ? .regular.tint(Tokens.Color.accent).interactive() : .regular, in: .circle
                )
                .disabled(!model.canAddLink)
        }
        .padding(.vertical, Metric.rowVertical)
    }
}
