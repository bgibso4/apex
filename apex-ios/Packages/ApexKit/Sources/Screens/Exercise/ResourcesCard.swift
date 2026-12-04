import ScreenModels
import SwiftUI
import Training

/// Resources (exercise turns 22a, 24a, 27b, 30a; APEX README, "Link rows"): one card, a row per link (its tile,
/// its title on up to two lines, the start of its address), then Add link, which opens the short sheet
/// (`AddLinkSheet`; the in-place field was turned down, turn 25). A tap opens the link; press and hold opens Apple's
/// menu, Edit link · Remove. Nothing is fetched yet, so every tile is the neutral one with the link mark (NEEDS BEN).
/// The one-time line under the card goes for good once the menu has been used (a default: the menu's opening cannot
/// be seen), kept in the database.
/// Design: design/export/app/exercise.dc.html, Resources (rows `padding:10px 0;gap:12px`; the tile 84 × 52,
/// radius 6, ringed; the title 14/700, the source 12/500 3 under; Add link 44 tall, 13/600, `gap:6px`).
struct ResourcesCard: View {
    @Bindable var model: ExerciseDetailModel
    @Environment(\.openURL) private var openURL

    private enum Metric {
        static let rowVertical: CGFloat = 10
        static let rowGap: CGFloat = 12
        static let tileWidth: CGFloat = 84
        static let tileHeight: CGFloat = 52
        static let linkMark: CGFloat = 18
        static let titleToSource: CGFloat = 3
        static let addHeight: CGFloat = 44
        static let addGap: CGFloat = 6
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
                    addRow
                }
            }
            if model.showsLinkHint {
                Text("Press and hold a link to edit or remove it.")
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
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
}
