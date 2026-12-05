import ScreenModels
import SwiftUI
import Training

/// Resources (exercise turns 22a, 24a, 27b, 30a; APEX README, "Link rows" and "Link previews"): one card, a row per
/// link (its tile, its title on up to two lines, the line under it: `ExerciseDetailModel.row`), then Add link, which
/// opens the short sheet (`LinkSheet`; the in-place field was turned down, turn 25). A link kept before its fetch
/// landed shows its address and the spinner, then fades to the page's title and picture. A tap opens the link;
/// press and hold opens Apple's menu, Edit link (the same sheet) · Remove. The one-time line under the card goes for
/// good once the menu has been used (a default: the menu's opening cannot be seen), kept in the database.
/// Design: design/export/app/exercise.dc.html, Resources (rows `padding:10px 0;gap:12px`; the tile `LinkTile`;
/// the title 14/700, the source 12/500 3 under; Add link 44 tall, 13/600, `gap:6px`).
struct ResourcesCard: View {
    @Bindable var model: ExerciseDetailModel
    @Environment(\.openURL) private var openURL

    private enum Metric {
        static let rowVertical: CGFloat = 10
        static let rowGap: CGFloat = 12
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
    }

    private func row(_ link: ExerciseLink) -> some View {
        Button {
            if let url = URL(string: link.address) { openURL(url) }
        } label: {
            let row = model.row(link)
            HStack(spacing: Metric.rowGap) {
                LinkTile(image: row.image, isFetching: row.isFetching, showsPlay: row.showsPlay)
                VStack(alignment: .leading, spacing: Metric.titleToSource) {
                    Text(row.title)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(2)
                        // Its own height, so a long title takes its second line (the demo's first link).
                        .fixedSize(horizontal: false, vertical: true)
                    Text(row.line)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentTransition(.opacity)
            }
            // README: "the row shows the address, then fades to the real title" (the demo's `apFadeIn .24s`).
            .animation(Tokens.Motion.contentSwap, value: row)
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
