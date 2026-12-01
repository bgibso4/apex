import SwiftUI

/// The app's sheet: the system's, with its grabber and the dimmed screen behind, a glass close button at the top
/// left, the title centred and one line under it. Swiping down or tapping outside closes it, as the system does.
/// Its fill is the demos' own, solid, and never the system's glass: the page does not read through it (Ben,
/// 2026-11-30: design/README.md, "Decided by Ben"), and its edge is the demos' rim, 1 pt of white at 12%
/// (`border:1px solid rgba(255,255,255,0.12)`), following the sheet's corners.
/// Design: APEX README, Actions › Sheets. The header's measurements are the preview demo's
/// (design/export/app/preview.dc.html); the line under the title is the type scale's 12/500, where the demo draws
/// 13 (overview-decisions, turn 5).
struct SheetFrame<Content: View>: View {
    enum Height {
        /// The large sheet, which stops under the status bar. Its content scrolls.
        case large
        /// As tall as what it holds.
        case content
    }

    let title: String
    let line: String
    var height = Height.large
    @ViewBuilder let content: Content

    @Environment(\.dismiss) private var dismiss
    /// The height of everything in the sheet, once it is laid out. Only a sheet as tall as its content asks.
    @State private var contentHeight: CGFloat?

    /// Instance constants: a generic type cannot hold static ones.
    /// The grabber's own room at the top: 8 above it, its 5, and 4 under it.
    private let headerTop: CGFloat = 17
    private let headerInset: CGFloat = 14
    private let titleToLine: CGFloat = 2
    private let lineToContent: CGFloat = 12
    private let contentBottom: CGFloat = 24
    private let rimWidth: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            header
            Text(line)
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textSecondary)
                .monospacedDigit()
                .padding(.top, titleToLine)
                .padding(.horizontal, Tokens.Spacing.screenPadding)
            switch height {
            case .large: ScrollView { padded }
            case .content: padded
            }
        }
        .padding(.top, headerTop)
        .frame(maxHeight: height == .large ? .infinity : nil, alignment: .top)
        // Its own height, whatever the sheet offers it: content taller than the first offer is still measured whole.
        .fixedSize(horizontal: false, vertical: height == .content)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { measured in
            if height == .content { contentHeight = measured }
        }
        .presentationDetents(detents)
        .presentationBackground {
            Tokens.Color.sheet
                .overlay { ContainerRelativeShape().strokeBorder(Tokens.Color.sheetRim, lineWidth: rimWidth) }
        }
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        Text(title)
            .font(Tokens.Typography.screenTitle)
            .foregroundStyle(Tokens.Color.text)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
            .overlay(alignment: .leading) {
                // The system's glass, so the phone's transparency setting applies to it.
                Button("Close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                    .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                    .glassEffect(.regular.interactive(), in: .circle)
            }
            .padding(.horizontal, headerInset)
    }

    private var padded: some View {
        content
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.top, lineToContent)
            .padding(.bottom, contentBottom)
    }

    private var detents: Set<PresentationDetent> {
        switch height {
        case .large: [.large]
        // Until the content has been measured, the system's own half sheet.
        case .content: [contentHeight.map(PresentationDetent.height) ?? .medium]
        }
    }
}
