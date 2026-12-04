import ScreenModels
import SwiftUI

/// That day on Session detail: Recovery · Sleep · Strain in thirds, from the recovery source (session-decisions,
/// Locked "That day"; 10b: a dash for a number not there), then the day's runs, a 40 pt row each after a hairline:
/// "Run" on the left, its distance and time on the right (Session Detail Demo `:22`). A row opens nothing, as
/// drawn. Design: the demo's card (`padding:14px 16px 4px`, the thirds' `padding-bottom:12px`, `gap:4px`, the row's
/// `height:40px`); with no run under the thirds, the card ends 16 under them.
struct ThatDayCard: View {
    let thatDay: SessionDetailPage.ThatDay
    let cardio: [CardioLine]

    private enum Metric {
        static let card = EdgeInsets.card(bottom: 16)
        static let cardWithRuns = EdgeInsets.card(bottom: 4)
        static let valueToLabel: CGFloat = 4
        static let thirdsToRuns: CGFloat = 12
        static let runRow: CGFloat = 40
    }

    var body: some View {
        Card(padding: cardio.isEmpty ? Metric.card : Metric.cardWithRuns) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    third(thatDay.recovery, "Recovery")
                    third(thatDay.sleep, "Sleep")
                    third(thatDay.strain, "Strain")
                }
                .padding(.bottom, cardio.isEmpty ? 0 : Metric.thirdsToRuns)
                ForEach(Array(cardio.enumerated()), id: \.offset) { _, line in
                    VStack(spacing: 0) {
                        Hairline()
                        HStack {
                            Text(line.kind)
                                .font(Tokens.Typography.buttonSecondary)
                                .foregroundStyle(Tokens.Color.text)
                            Spacer()
                            Text(line.detail)
                                .font(Tokens.Typography.note)
                                .foregroundStyle(Tokens.Color.textSecondary)
                        }
                        .frame(height: Metric.runRow)
                    }
                }
            }
        }
    }

    private func third(_ value: String, _ label: String) -> some View {
        VStack(spacing: Metric.valueToLabel) {
            Text(value)
                .font(Tokens.Typography.recordValue)
                .monospacedDigit()
                .foregroundStyle(Tokens.Color.text)
            Eyebrow(text: label)
        }
        .frame(maxWidth: .infinity)
    }
}
