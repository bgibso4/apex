import SwiftUI

/// The app's sheet: the system's, with its grabber and the dimmed screen behind, a glass close button at the top
/// left, the title centred and one line under it. Swiping down or tapping outside closes it, as the system does.
/// Its fill is the demos' own, solid, and never the system's glass: the page does not read through it (Ben,
/// 2026-11-30: design/README.md, "Decided by Ben"), and its edge is the demos' rim, 1 pt of white at 12%
/// (`border:1px solid rgba(255,255,255,0.12)`), following the sheet's corners.
/// Design: APEX README, Actions › Sheets. The header's measurements are the preview demo's
/// (design/export/app/preview.dc.html); the line under the title is the type scale's 12/500, where the demo draws
/// 13 (overview-decisions, turn 5).
struct SheetFrame<Content: View, Trailing: View>: View {
    enum Height {
        /// The large sheet, which stops under the status bar.
        case large
        /// As tall as what it holds.
        case content
    }

    /// Nil for a sheet whose design draws no title row (Home's check-in): the grabber's room alone, then the content.
    /// It is closed by its handle, the dimmed screen and a swipe, and by its own buttons.
    let title: String?
    /// The line under the title; a sheet with none (the set editor) has none.
    let line: String?
    var height = Height.large
    /// The blue ✓ at the top right, for a sheet that keeps a change (APEX README, "Workout session, set editor":
    /// as Add link). Without it the sheet has its close button alone.
    var done: (() -> Void)?
    /// The ✓ is greyed and does nothing while what the sheet holds cannot be kept.
    var canBeDone = true
    /// A sheet's own glass button at the top right in the ✓'s place: a run's detail sheet's ••• menu (the Run demo's
    /// `ddOpen`). Drawn as the close button is.
    let trailing: Trailing?
    let content: Content

    @Environment(\.dismiss) private var dismiss
    /// The height of the grabber's room, the title and the line, and of the content under them, once laid out.
    /// Only a sheet as tall as its content asks.
    @State private var headerHeight: CGFloat?
    @State private var contentHeight: CGFloat?

    /// Instance constants: a generic type cannot hold static ones.
    /// The grabber's own room at the top: 8 above it, its 5, and 4 under it.
    private let headerTop: CGFloat = 17
    private let headerInset: CGFloat = 14
    private let titleToLine: CGFloat = 2
    private let lineToContent: CGFloat = 12
    private let contentBottom: CGFloat = 24
    private let rimWidth: CGFloat = 1

    init(
        title: String?,
        line: String?,
        height: Height = .large,
        done: (() -> Void)? = nil,
        canBeDone: Bool = true,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.line = line
        self.height = height
        self.done = done
        self.canBeDone = canBeDone
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        // A navigation container with no bar. It was for SwiftUI's keyboard toolbar, which `KeyboardBar` replaced on
        // 2026-12-03; kept until the pictures show that removing it changes nothing.
        NavigationStack {
            sheet
                .toolbar(.hidden, for: .navigationBar)
                .containerBackground(.clear, for: .navigation)
        }
        .presentationDetents(detents)
        .presentationBackground {
            Tokens.Color.sheet
                .overlay { ContainerRelativeShape().strokeBorder(Tokens.Color.sheetRim, lineWidth: rimWidth) }
        }
        .presentationDragIndicator(.visible)
    }

    private var sheet: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                if let title { header(title) }
                if let line {
                    Text(line)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                        .monospacedDigit()
                        .padding(.top, titleToLine)
                        .padding(.horizontal, Tokens.Spacing.screenPadding)
                }
            }
            .padding(.top, headerTop)
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { headerHeight = $0 }
            // Both heights scroll: with the keyboard up, the scrolling area ends at its bar and what is under it can
            // be scrolled up into view (APEX README, "Forms and editing" › Keyboard). A short sheet as tall as its
            // content does not move until then.
            ScrollView {
                padded.onGeometryChange(for: CGFloat.self, of: \.size.height) { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            // The keyboard's bar, on the keys while a field in the sheet types: the sheet scrolls to its top.
            .keyboardBarHost()
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(Tokens.Typography.screenTitle)
            .foregroundStyle(Tokens.Color.text)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
            .overlay(alignment: .leading) {
                // The system's glass, so the phone's transparency setting applies to it.
                glassButton(Button("Close", systemImage: "xmark") { dismiss() })
            }
            .overlay(alignment: .trailing) {
                if let trailing {
                    glassButton(trailing)
                } else if let done {
                    Button("Done", systemImage: "checkmark", action: done)
                        .labelStyle(.iconOnly)
                        .font(Tokens.Typography.cardName)
                        // Greyed while nothing can be kept: the run demo's ✓ (`okBg`, `okFg`).
                        .foregroundStyle(canBeDone ? Tokens.Color.onAccent : Tokens.Color.textMuted)
                        .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
                        .glassEffect(
                            canBeDone ? .regular.tint(Tokens.Color.accent).interactive() : .regular, in: .circle
                        )
                        .disabled(!canBeDone)
                        // Its own name: the keyboard's bar has a Done of its own.
                        .accessibilityIdentifier("sheet.done")
                }
            }
            .padding(.horizontal, headerInset)
    }

    private func glassButton(_ button: some View) -> some View {
        button
            .labelStyle(.iconOnly)
            .font(Tokens.Typography.cardName)
            .foregroundStyle(Tokens.Color.text)
            .frame(width: Tokens.Size.tapTarget, height: Tokens.Size.tapTarget)
            .glassEffect(.regular.interactive(), in: .circle)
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
        case .content:
            // Rounded up: a fraction of a point short would let a sheet at rest scroll by it.
            [headerHeight.flatMap { header in contentHeight.map { .height((header + $0).rounded(.up)) } } ?? .medium]
        }
    }
}

extension SheetFrame where Trailing == Never {
    /// A sheet with its close button and, where it keeps a change, the ✓.
    init(
        title: String?,
        line: String?,
        height: Height = .large,
        done: (() -> Void)? = nil,
        canBeDone: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.line = line
        self.height = height
        self.done = done
        self.canBeDone = canBeDone
        trailing = nil
        self.content = content()
    }
}
