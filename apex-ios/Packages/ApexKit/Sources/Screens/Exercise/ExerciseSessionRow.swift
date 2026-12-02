import ScreenModels
import SwiftUI

/// A session of the exercise: the date tile, its sets with the PR tag, "RPE 8 · Pillars" under them, and its
/// est. 1RM (a main lift) or RPE (an accessory) at the right (APEX README, "Exercise session rows"; turn 21a, 50
/// r2b). The same row on the card and on the Sessions page.
/// Design: design/export/app/exercise.dc.html (`gap:12px;padding:10px 0`; the tile `width:36px`, its weekday 11/700
/// uppercase, its day 18/700; the lines `gap:3px`, the sets 14/700 with the tag `gap:6px`, the line 12/500; the
/// number 15/700 in the secondary grey).
struct ExerciseSessionRow: View {
    let session: ExerciseSession
    let isMainLift: Bool

    private enum Metric {
        static let gap: CGFloat = 12
        static let padding: CGFloat = 10
        static let tile: CGFloat = 36
        /// The tile's weekday: `letter-spacing:0.5px`.
        static let weekdayTracking: CGFloat = 0.5
        static let lines: CGFloat = 3
        static let tag: CGFloat = 6
    }

    var body: some View {
        HStack(spacing: Metric.gap) {
            VStack(spacing: 0) {
                Text(session.weekday.uppercased())
                    .font(Tokens.Typography.eyebrow)
                    .tracking(Metric.weekdayTracking)
                    .foregroundStyle(Tokens.Color.textMuted)
                Text(session.dayOfMonth)
                    .font(Tokens.Typography.tileDay)
                    .foregroundStyle(Tokens.Color.text)
            }
            .frame(width: Metric.tile)
            VStack(alignment: .leading, spacing: Metric.lines) {
                HStack(spacing: Metric.tag) {
                    Text(session.setsLine)
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(1)
                    if session.hasRecord { RecordTag(isShown: true) }
                }
                Text(session.meta(isMainLift: isMainLift))
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(session.number(isMainLift: isMainLift))
                .font(Tokens.Typography.recordValue)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
        .padding(.vertical, Metric.padding)
        .contentShape(.rect)
    }
}
