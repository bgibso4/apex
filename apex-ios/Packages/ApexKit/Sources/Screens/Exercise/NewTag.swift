import SwiftUI

/// "New": a record set in the last two weeks.
/// Design: design/export/app/exercise.dc.html (16 tall, `padding:0 5px`, 11/700 moss on moss at 14%).
struct NewTag: View {
    private static let sidePadding: CGFloat = 5

    var body: some View {
        Text("New")
            .font(Tokens.Typography.eyebrow)
            .foregroundStyle(Tokens.Color.moss)
            .padding(.horizontal, Self.sidePadding)
            .frame(height: Tokens.Size.recordTag)
            .background(Tokens.Color.mossTag, in: Capsule())
            .fixedSize()
    }
}
