import ScreenModels
import SwiftUI

/// The period between its arrows, under the tab's title at the right: the page's dates, or on Program the program's
/// name (progress-decisions 26b, 14a: "definitely the plain arrows"). An arrow with nowhere to go is dim.
/// Design: design/export/app/progress.dc.html (`width:26px;height:24px` arrows, a 14 px chevron, 13/600 grey).
struct PeriodControl: View {
    let label: String
    let canGoBack: Bool
    let canGoForward: Bool
    /// The label slides in from the side an arrow moved toward, on each turn (motion 23a).
    let turns: PeriodTurns
    let back: () -> Void
    let forward: () -> Void

    private enum Metric {
        static let arrow = CGSize(width: 26, height: 24)
        /// `gap:2px`.
        static let gap: CGFloat = 2
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            arrow("chevron.left", "Earlier", isLit: canGoBack, action: back)
            Text(label)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .lineLimit(1)
                // The outgoing words clear and the new ones fade in, never the two at once (decisions page, phone).
                .fadesIn(on: label)
                .turnsIn(turns)
            arrow("chevron.right", "Later", isLit: canGoForward, action: forward)
        }
    }

    private func arrow(_ symbol: String, _ name: String, isLit: Bool, action: @escaping () -> Void) -> some View {
        // Drawn in the label, so the whole 44-point box takes a tap (issue 378). `.plain`, not `DrawnButtonStyle`:
        // `.plain` dims a disabled button, and the pictures hold that dim arrow (NEEDS BEN: drawn darker than the
        // demo's `#3A3D45` by it).
        Button(action: action) {
            Label(name, systemImage: symbol)
                .labelStyle(.iconOnly)
                // The demo's chevron is 14 px with a 2.6 px stroke: the symbol at the eyebrow's size and weight.
                .font(Tokens.Typography.eyebrow)
                // The demo's dim arrow is `#3A3D45`, the grey of a plain bar.
                .foregroundStyle(isLit ? Tokens.Color.text : Tokens.Color.barPlain)
                .frame(width: Metric.arrow.width, height: Metric.arrow.height)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isLit)
    }
}

extension View {
    /// Brings the view in from the side an arrow moved toward, each time one turns the page: 40 pt over 420 ms
    /// (progress-decisions, motion 23a).
    func turnsIn(_ turns: PeriodTurns) -> some View {
        slidesIn(
            from: turns.lastWentBack ? .leading : .trailing,
            on: turns.count,
            by: Tokens.Motion.Distance.periodSlide,
            animation: Tokens.Motion.periodSlide
        )
    }
}
