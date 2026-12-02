import SwiftUI

/// The period between its arrows, under the tab's title at the right: the page's dates, or on Program the program's
/// name (progress-decisions 26b, 14a: "definitely the plain arrows"). An arrow with nowhere to go is dim.
/// Design: design/export/app/progress.dc.html (`width:26px;height:24px` arrows, a 14 px chevron, 13/600 grey).
struct PeriodControl: View {
    let label: String
    let canGoBack: Bool
    let canGoForward: Bool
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
            arrow("chevron.right", "Later", isLit: canGoForward, action: forward)
        }
    }

    private func arrow(_ symbol: String, _ name: String, isLit: Bool, action: @escaping () -> Void) -> some View {
        Button(name, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            // The demo's chevron is 14 px with a 2.6 px stroke: the symbol at the eyebrow's size and weight.
            .font(Tokens.Typography.eyebrow)
            // The demo's dim arrow is `#3A3D45`, the grey of a plain bar.
            .foregroundStyle(isLit ? Tokens.Color.text : Tokens.Color.barPlain)
            .frame(width: Metric.arrow.width, height: Metric.arrow.height)
            .contentShape(.rect)
            .disabled(!isLit)
    }
}
