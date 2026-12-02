import ScreenModels
import SwiftUI

/// That day on Session detail: Recovery · Sleep · Strain in thirds, from the recovery source (session-decisions,
/// Locked "That day"; 10b: a dash for a number not there). The demo's Run row under it is left out until cardio
/// is logged (NEEDS BEN). Design: the demo's card (`padding:14px 16px 4px`, the thirds' `padding-bottom:12px`,
/// `gap:4px`); with no row under the thirds, the card ends 16 under them.
struct ThatDayCard: View {
    let thatDay: SessionDetailPage.ThatDay

    private enum Metric {
        static let card = EdgeInsets.card(bottom: 16)
        static let valueToLabel: CGFloat = 4
    }

    var body: some View {
        Card(padding: Metric.card) {
            HStack(spacing: 0) {
                third(thatDay.recovery, "Recovery")
                third(thatDay.sleep, "Sleep")
                third(thatDay.strain, "Strain")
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
