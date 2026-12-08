import SwiftUI

/// A row inside a card of exercises: the name, its line under it, and at the right what the list shows there. All
/// exercises draws it, and the lab's Cards for Swap (`SwapCardsList`). Design: the All Exercises Demo's row
/// (design/export/app/exercises.dc.html: `min-height:56px`, `gap:10px`, `padding:8px 14px 8px 0`; the name 14/700,
/// its line 12/500 grey `margin-top:2px`; the best 15/700 in the second grey, its unit 12/500 `margin-left:3px`).
struct ExerciseCardRow<Trailing: View>: View {
    let name: String
    let line: String
    @ViewBuilder let trailing: Trailing

    private typealias Metric = ExerciseCardRowMetric

    var body: some View {
        HStack(spacing: Metric.gap) {
            VStack(alignment: .leading, spacing: Metric.line) {
                Text(name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                    .lineLimit(1)
                Text(line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.vertical, Metric.vertical)
        .padding(.trailing, Metric.trailing)
        .frame(minHeight: Metric.height)
    }
}

/// `ExerciseCardRow`'s measurements, outside it since a generic type holds no stored statics.
private enum ExerciseCardRowMetric {
    static let height: CGFloat = 56
    static let gap: CGFloat = 10
    static let vertical: CGFloat = 8
    static let trailing: CGFloat = 14
    static let line: CGFloat = 2
}
