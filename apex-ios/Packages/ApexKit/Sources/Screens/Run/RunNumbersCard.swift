import SwiftUI

/// A run's one tonal card: Distance | Time side by side, a line between them, and Pace at its foot (run-decisions
/// 12b, 15b). Log a run types into its two halves; the detail sheet reads them.
/// Design: design/export/app/run.dc.html, the Log/Edit sheet and the detail sheet (`background:rgba(237,238,240,0.06);
/// border-radius:10px`; the foot `border-top:1px; padding:10px 0 11px`, 12/500 grey with the pace 600 white).
struct RunNumbersCard<Distance: View, Time: View>: View {
    /// "9:25 /mi", or nil until there is a distance and a time.
    let pace: String?
    @ViewBuilder let distance: Distance
    @ViewBuilder let time: Time

    /// Instance constants: a generic type cannot hold static ones.
    private let footTop: CGFloat = 10
    private let footBottom: CGFloat = 11

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                distance.frame(maxWidth: .infinity)
                Hairline(.vertical, color: Tokens.Color.listLine)
                time.frame(maxWidth: .infinity)
            }
            .fixedSize(horizontal: false, vertical: true)
            Hairline(color: Tokens.Color.listLine)
            Text("Pace \(Text(pace ?? "–").font(Tokens.Typography.footnote).foregroundStyle(Tokens.Color.text))")
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textSecondary)
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .padding(.top, footTop)
                .padding(.bottom, footBottom)
        }
        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
    }
}
