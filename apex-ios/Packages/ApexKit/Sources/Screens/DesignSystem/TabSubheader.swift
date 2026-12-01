import SwiftUI

/// The line under a tab's large title: where the run is, "Pillars · Week 3 of 11 · Hypertrophy". Closer to the
/// title than a card is, and it scrolls away with it.
/// Design: APEX README, Large titles; the gap is the Home demo's and the Workout demo's
/// (design/export/app/home.dc.html, workout.dc.html).
struct TabSubheader: View {
    let text: String

    private static let titleToLine: CGFloat = 2

    var body: some View {
        Text(text)
            .font(Tokens.Typography.value)
            .foregroundStyle(Tokens.Color.textSecondary)
            .lineLimit(1)
            .padding(.top, Self.titleToLine)
    }
}
