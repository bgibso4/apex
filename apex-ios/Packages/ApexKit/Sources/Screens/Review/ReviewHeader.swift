import SwiftUI

/// The review's top: a bar per frame, white up to the one shown and faint after, then "Pillars · program review" and a
/// bare ✕ (4a, 5a). The demo's measurements: the bars 8 under the status bar, 16 in, 4 apart, 3 tall with 2 corners;
/// the row 4 under them, 16 in at the left and 8 at the right, ✕'s tap area 44 square.
struct ReviewHeader: View {
    let title: String
    let frame: Int
    let count: Int
    let close: () -> Void

    private static let barsTop: CGFloat = 8
    private static let barsSides: CGFloat = 16
    private static let barGap: CGFloat = 4
    private static let barHeight: CGFloat = 3
    private static let barCorner: CGFloat = 2
    private static let rowTop: CGFloat = 4
    private static let rowLeading: CGFloat = 16
    private static let rowTrailing: CGFloat = 8
    private static let closeSize: CGFloat = 44

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Self.barGap) {
                ForEach(0..<count, id: \.self) { index in
                    RoundedRectangle(cornerRadius: Self.barCorner)
                        .fill(index <= frame ? Tokens.Color.text : Tokens.Color.reviewBarAhead)
                        .frame(height: Self.barHeight)
                }
            }
            // A bar turns white or faint at once, its colour fading (the demo's .2 s).
            .animation(Tokens.Motion.revealFadeOut, value: frame)
            .padding(.top, Self.barsTop)
            .padding(.horizontal, Self.barsSides)
            HStack(spacing: 0) {
                Text(title)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                Spacer(minLength: 0)
                Button("Close", systemImage: "xmark", action: close)
                    .labelStyle(.iconOnly)
                    .buttonStyle(
                        DrawnButtonStyle { label in
                            label
                                // The demo's cross is 10 wide, a 1.8 stroke (a 20 pt svg drawn 12 of its 24): the
                                // symbol at 13 semibold, not the 20 pt box.
                                .font(Tokens.Typography.value)
                                .foregroundStyle(Tokens.Color.text)
                                .frame(width: Self.closeSize, height: Self.closeSize)
                        })
            }
            .padding(.top, Self.rowTop)
            .padding(.leading, Self.rowLeading)
            .padding(.trailing, Self.rowTrailing)
        }
    }
}
