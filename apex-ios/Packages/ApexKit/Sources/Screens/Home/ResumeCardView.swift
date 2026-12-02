import ScreenModels
import SwiftUI

/// Home's Today card while a workout is open: the heading, the time since its start ticking, a segment per
/// exercise and Resume Workout. Design: Home Explorations 10a (Locked) and its bar, 11a ii (Locked: done in grey,
/// the current one blue, the rest the track), whose CSS the constants cite.
struct ResumeCardView: View {
    let card: ResumeCard
    let resume: () -> Void

    private enum Metric {
        /// 11a ii: `margin-top:12px` above the bar.
        static let lineToBar: CGFloat = 12
        /// `gap:3px` between segments.
        static let segmentGap: CGFloat = 3
        /// `height:4px`.
        static let segmentHeight: CGFloat = 4
        /// `margin-top:16px` above the button.
        static let barToButton: CGFloat = 16
    }

    /// 10a's `padding:16px`, as the other cards in Today's place.
    private static let padding = EdgeInsets.card(top: 16, bottom: 16)

    var body: some View {
        Card(padding: Self.padding) {
            VStack(alignment: .leading, spacing: 0) {
                TimelineView(.periodic(from: card.startedAt, by: 1)) { context in
                    CardHeading(eyebrow: card.eyebrow, title: card.title, line: card.line(at: context.date))
                }
                HStack(spacing: Metric.segmentGap) {
                    ForEach(card.segments.indices, id: \.self) { index in
                        Capsule()
                            .fill(Self.color(of: card.segments[index]))
                            .frame(height: Metric.segmentHeight)
                    }
                }
                .padding(.top, Metric.lineToBar)
                Button(card.primary, action: resume)
                    .buttonStyle(.primary)
                    .padding(.top, Metric.barToButton)
            }
        }
    }

    private static func color(of segment: ResumeCard.Segment) -> Color {
        switch segment {
        case .done: Tokens.Color.textSecondary
        case .current: Tokens.Color.accent
        case .ahead: Tokens.Color.border
        }
    }
}
