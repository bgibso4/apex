import SwiftUI

/// An entry of a graph's legend: its swatch and its word, or its word alone with no swatch. The est. 1RM graph's
/// and the Weight graph's, each centred as a group under its graph. Design: design/export/app/exercise.dc.html and
/// accessory.dc.html (`font-size:11px;font-weight:600`, each swatch's `gap:5px`; the gap between entries and a line's swatch are
/// `TrendStyle`'s).
struct LegendItem<Swatch: View>: View {
    let text: String
    @ViewBuilder let swatch: () -> Swatch

    init(_ text: String, @ViewBuilder swatch: @escaping () -> Swatch) {
        self.text = text
        self.swatch = swatch
    }

    var body: some View {
        HStack(spacing: LegendMetric.swatchToWord) {
            swatch()
            Text(text)
                .font(Tokens.Typography.metricLabel)
                .foregroundStyle(Tokens.Color.textMuted)
        }
    }
}

extension LegendItem where Swatch == EmptyView {
    /// A word with no swatch: "No PR in this range".
    init(_ text: String) { self.init(text) { EmptyView() } }
}

/// Outside `LegendItem`, which as a generic type holds no stored constant.
private enum LegendMetric {
    static let swatchToWord: CGFloat = 5
}
