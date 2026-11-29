import ScreenModels
import SwiftUI

/// The week as seven day tiles, from the day the program's week opens on, the training days lit.
/// Design: APEX README, Program overview ("the training days as seven day tiles (M–S, training days lit)",
/// turn 13b). The measurements are the preview demo's (design/export/app/preview.dc.html); the corners and the
/// letter are the design system's nested radius and its 12 pt text, where the demo draws 8 and 12/600.
struct DayTiles: View {
    let days: [DayTile]

    private enum Metric {
        static let gap: CGFloat = 6
        static let height: CGFloat = 28
        static let outline: CGFloat = 1
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.Radius.nested)
        HStack(spacing: Metric.gap) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                Text(day.letter)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(day.isTrainingDay ? Tokens.Color.text : Tokens.Color.textMuted)
                    .frame(maxWidth: .infinity, minHeight: Metric.height)
                    .background {
                        if day.isTrainingDay {
                            shape.fill(Tokens.Color.tileLit)
                        } else {
                            shape.strokeBorder(Tokens.Color.border, lineWidth: Metric.outline)
                        }
                    }
            }
        }
    }
}
