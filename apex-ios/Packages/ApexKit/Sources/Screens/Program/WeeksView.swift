import ScreenModels
import SwiftUI

/// A program's Weeks: with a run, This week first, a row per session (and "Dated when you resume" at its right
/// while a pause leaves some undated); then every week under its block, each opening in place. Design: APEX
/// README, Program overview ("Weeks: This week …, then every week grouped by block") and Program preview ("no This
/// week").
struct WeeksView: View {
    let content: ProgramContentModel

    var body: some View {
        if let thisWeek = content.thisWeek, !thisWeek.isEmpty {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                SectionLabel(text: "This week", note: content.thisWeekNote)
                Card(form: .rows) {
                    VStack(spacing: 0) {
                        ForEach(Array(thisWeek.enumerated()), id: \.offset) { index, line in
                            if index > 0 {
                                Hairline()
                            }
                            SessionRow(line: line, open: content.open(session:))
                        }
                    }
                }
            }
        }
        ForEach(content.blocks) { block in
            WeeksBlockCard(
                block: block,
                openWeeks: content.openWeeks,
                toggle: content.toggle(week:),
                openSession: content.open(session:)
            )
        }
    }
}
