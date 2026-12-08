import ScreenModels
import SwiftUI

/// Frames 2 to 5: the eyebrow, the big number with its grey unit on its baseline, the line under it, then its rows;
/// on Personal records, "and N more" under the first three, which opens the rest in place and folds away (4c). The
/// demo's measurements: the number 18 under the eyebrow, the line 8 under it, the rows straight under it on You
/// showed up, 18 under on Stronger and 14 on the other two; "and N more" 10 above and below, 12 to its right.
struct ReviewStory: View {
    let story: ProgramReview.Story
    let recordsOpen: Bool
    let openRecords: () -> Void

    private static let heroTop: CGFloat = 18
    private static let lineTop: CGFloat = 8
    private static let moreVertical: CGFloat = 10
    private static let moreTrailing: CGFloat = 12
    private static let strongerRowsTop: CGFloat = 18
    private static let otherRowsTop: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ReviewEyebrow(text: story.eyebrow)
            hero
                .padding(.top, Self.heroTop)
            ReviewLine(text: story.line)
                .padding(.top, Self.lineTop)
            ReviewRows(rows: story.rows, more: recordsOpen ? story.more : [])
                .padding(.top, rowsTop)
            if !story.more.isEmpty, !recordsOpen {
                // r4: the list grows to its real height and the frame recentres with it; the link folds away.
                Button("and \(story.more.count) more") {
                    withAnimation(Tokens.Motion.reviewMoreOpen) { openRecords() }
                }
                .buttonStyle(
                    DrawnButtonStyle { label in
                        label
                            .font(Tokens.Typography.buttonSecondary)
                            .foregroundStyle(Tokens.Color.accent)
                            .padding(.vertical, Self.moreVertical)
                            .padding(.trailing, Self.moreTrailing)
                    }
                )
                .transition(.opacity.animation(Tokens.Motion.reviewMoreLinkOut))
            }
        }
    }

    private var hero: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            ReviewCount(story: story)
                .font(Tokens.Typography.reviewHero)
                .tracking(Tokens.Typography.reviewHeroTracking)
                .foregroundStyle(Tokens.Color.text)
            Text(story.unit)
                .font(Tokens.Typography.reviewHeroUnit)
                .foregroundStyle(Tokens.Color.textSecondary)
        }
        .lineLimit(1)
        .lineBox(Tokens.Typography.reviewHeroLineSpacing)
    }

    private var rowsTop: CGFloat {
        switch story.kind {
        case .showedUp: 0
        case .stronger: Self.strongerRowsTop
        case .records, .extraWork: Self.otherRowsTop
        }
    }
}
