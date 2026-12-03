import SwiftUI

/// One half of a run's card: its label over the number, big, with the unit small after it. While it is typed in, its
/// label and a caret are in the accent and the half is tinted and ringed; with nothing typed its placeholder is dim.
/// Design: design/export/app/run.dc.html (`margin:5px;border-radius:8px;padding:9px 0 11px`; the number
/// `margin-top:10px`, 30/800; the caret `width:2px;height:28px`; the unit 14/600 `margin-left:5px`; `focSt`: the
/// accent at 10% and a 1.5 ring).
struct RunNumberCell: View {
    let label: String
    /// What it says: the typed value, or its placeholder ("0.0", "0:00").
    let value: String
    var unit: String?
    /// Nothing typed: the placeholder is dim.
    var isEmpty = false
    var isFocused = false

    private enum Metric {
        static let inset: CGFloat = 5
        static let radius: CGFloat = 8
        static let top: CGFloat = 9
        static let bottom: CGFloat = 11
        static let labelToNumber: CGFloat = 10
        static let caretWidth: CGFloat = 2
        static let caretHeight: CGFloat = 28
        static let caretGap: CGFloat = 2
        static let unitGap: CGFloat = 5
        static let ring: CGFloat = 1.5
    }

    var body: some View {
        VStack(spacing: Metric.labelToNumber) {
            Eyebrow(text: label, color: isFocused ? Tokens.Color.accent : Tokens.Color.textMuted)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(value)
                    .font(Tokens.Typography.recordLarge)
                    .tracking(Tokens.Typography.recordLargeTracking)
                    .foregroundStyle(isEmpty ? Tokens.Color.textDim : Tokens.Color.text)
                    .monospacedDigit()
                if isFocused {
                    Capsule()
                        .fill(Tokens.Color.accent)
                        .frame(width: Metric.caretWidth, height: Metric.caretHeight)
                        .padding(.leading, Metric.caretGap)
                        .alignmentGuide(.lastTextBaseline) { $0[.bottom] }
                }
                if let unit {
                    Text(unit)
                        .font(Tokens.Typography.buttonSecondary)
                        .foregroundStyle(Tokens.Color.textMuted)
                        .padding(.leading, Metric.unitGap)
                }
            }
            .lineLimit(1)
        }
        .padding(.top, Metric.top)
        .padding(.bottom, Metric.bottom)
        .frame(maxWidth: .infinity)
        .background(
            isFocused ? Tokens.Color.accentTint : .clear,
            in: RoundedRectangle(cornerRadius: Metric.radius)
        )
        .overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: Metric.radius)
                    .strokeBorder(Tokens.Color.accent, lineWidth: Metric.ring)
            }
        }
        .padding(Metric.inset)
    }
}
