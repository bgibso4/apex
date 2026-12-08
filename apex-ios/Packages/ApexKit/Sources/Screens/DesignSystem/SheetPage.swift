import SwiftUI

/// A page of the app's sheet (`SheetFrame`): a glass close button at the top left, the title centred and one line
/// under it, then what it holds, scrolling, with the keyboard's bar under it while a field types. The sheet's first
/// page; a sheet with two (Ben, 2026-12-03: "no sheet on a sheet") pushes its second in the sheet's own navigation
/// container, which has a glass back chevron in the close button's place (`isPushed`; the lead, 2026-12-03).
/// Design: APEX README, Actions › Sheets. The header's measurements are the preview demo's
/// (design/export/app/preview.dc.html); the line under the title is the type scale's 12/500, where the demo draws
/// 13 (overview-decisions, turn 5).
struct SheetPage<Content: View, Trailing: View>: View {
    /// Nil for a sheet whose design draws no title row (Home's check-in): the grabber's room alone, then the content.
    let title: String?
    /// The line under the title; a sheet with none (the set editor) has none.
    let line: String?
    /// The blue ✓ at the top right, for a sheet that keeps a change (APEX README, "Workout session, set editor":
    /// as Add link). Without it the page has its close button alone.
    var done: (() -> Void)?
    /// The ✓ is greyed and does nothing while what the page holds cannot be kept.
    var canBeDone = true
    /// A sheet's own button at the top right in the ✓'s place, which draws its own glass: the exercise picker's Filter
    /// (`sheetGlassButton`), a run's detail sheet's ••• (`SheetMenu`; the Run demo's `ddOpen`).
    let trailing: Trailing?
    /// The height of the grabber's room, the title and the line, and of the content under them, once laid out, for a
    /// short sheet to find where it rests.
    @Binding var headerHeight: CGFloat?
    @Binding var contentHeight: CGFloat?
    /// The keyboard's bar's height while a field in the page types, 0 otherwise.
    @Binding var barHeight: CGFloat
    let content: Content
    /// A page pushed inside the sheet: its button at the top left goes back to the first page.
    let isPushed: Bool

    @Environment(\.dismiss) private var dismiss

    /// Instance constants: a generic type cannot hold static ones.
    /// The grabber's own room at the top: 8 above it, its 5, and 4 under it.
    private let headerTop: CGFloat = 17
    private let titleToLine: CGFloat = 2
    private let contentBottom: CGFloat = 24

    init(
        title: String?,
        line: String?,
        done: (() -> Void)?,
        canBeDone: Bool,
        trailing: Trailing?,
        headerHeight: Binding<CGFloat?>,
        contentHeight: Binding<CGFloat?>,
        barHeight: Binding<CGFloat>,
        isPushed: Bool = false,
        content: Content
    ) {
        self.title = title
        self.line = line
        self.done = done
        self.canBeDone = canBeDone
        self.trailing = trailing
        _headerHeight = headerHeight
        _contentHeight = contentHeight
        _barHeight = barHeight
        self.content = content
        self.isPushed = isPushed
    }

    var body: some View {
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
            // The header stays on the sheet's solid fill, and the content scrolls under it only from a little below
            // its last line: a row scrolled up never reads through or touches the subtitle (Ben, 2026-12-07, on Swap:
            // "a little bit more buffer on the title and subtitle ... when we scroll"). At rest the content sits where
            // it did, this room having been the content's own top padding until then.
            .padding(.bottom, Tokens.Spacing.sheetHeaderBottom)
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { headerHeight = $0 }
            // Both heights scroll: with the keyboard up, the scrolling area ends at its bar and what is under it can
            // be scrolled up into view (APEX README, "Forms and editing" › Keyboard). A short sheet resting at its own
            // height does not move until then; one resting at half scrolls what runs on past its foot.
            ScrollView {
                padded.onGeometryChange(for: CGFloat.self, of: \.size.height) { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            // The keyboard's bar, on the keys while a field in the sheet types: the sheet scrolls to its top, and a
            // sheet as tall as its content grows by the bar, so the bar takes none of the content's room (issue 357).
            .keyboardBarHost(height: $barHeight)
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
                // `dismiss` closes the sheet from its first page and pops a page pushed in it.
                Button(isPushed ? "Back" : "Close", systemImage: isPushed ? "chevron.left" : "xmark") { dismiss() }
                    .sheetGlassButton()
            }
            .overlay(alignment: .trailing) {
                if let trailing {
                    trailing
                } else if let done {
                    Button("Done", systemImage: "checkmark", action: done)
                        // Greyed while nothing can be kept: the run demo's ✓ (`okBg`, `okFg`). Set before the icon's
                        // styling, so it wins over its text colour.
                        .foregroundStyle(canBeDone ? Tokens.Color.onAccent : Tokens.Color.textMuted)
                        .sheetHeaderIcon()
                        .glassEffect(
                            canBeDone ? .regular.tint(Tokens.Color.accent).interactive() : .regular, in: .circle
                        )
                        .disabled(!canBeDone)
                        // Its own name: the keyboard's bar has a Done of its own.
                        .accessibilityIdentifier("sheet.done")
                }
            }
            .padding(.horizontal, Tokens.Spacing.sheetInset)
    }

    private var padded: some View {
        content
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.bottom, contentBottom)
    }
}
