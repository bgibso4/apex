import ScreenModels
import SwiftUI

/// Home's Today once the day's workout is done: the earned card with "✓ Session complete", the session's name, the
/// day and Time · Sets · PR. Home makes the whole card the button. Design: Home Explorations 13c (Locked, "lighter
/// stats").
struct EveningCardView: View {
    let card: EveningCard

    var body: some View {
        EarnedCard(eyebrow: card.eyebrow, title: card.title, line: card.date, stats: card.stats)
    }
}
