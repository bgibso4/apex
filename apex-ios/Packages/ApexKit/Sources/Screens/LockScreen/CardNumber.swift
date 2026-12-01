import ScreenModels
import SwiftUI

/// The card's big place in its colour (layout 5, issue 153): the rest counting down in blue, "+0:23" counting up in
/// moss once it is over, the next set's weight in white. Nothing once every set is logged. The Dynamic Island draws
/// the same at its own size.
struct CardNumber: View {
    let face: CardFace
    let clock: ClockDrawing
    let font: Font

    var body: some View {
        switch face {
        case .resting(let until):
            CardClockText(way: .countdown(until: until), clock: clock)
                .font(font)
                .foregroundStyle(Tokens.Color.accent)
        case .restOver(let since):
            HStack(spacing: 0) {
                Text(verbatim: "+")
                CardClockText(way: .countUp(since: since), clock: clock)
            }
            .font(font)
            .foregroundStyle(Tokens.Color.moss)
        case .set(_, let big):
            Text(big)
                .font(font)
                .foregroundStyle(Tokens.Color.text)
        case .allLogged:
            EmptyView()
        }
    }
}
