import SwiftUI

/// A list under its label: the label (with its note at the right, where it has one) over one card of rows, edge to
/// edge inside it. A session laid out and the Workout tab's Logged today are drawn with it; the rows and the hairlines
/// between them are the caller's. Design: design/export/app/workout.dc.html (`secs`: the label, then `cardOf`'s card,
/// `padding:0 16px`).
struct ListSection<Rows: View>: View {
    let title: String
    var note: String?
    @ViewBuilder let rows: () -> Rows

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: title, note: note)
            Card(padding: .cardRows) {
                VStack(spacing: 0, content: rows)
            }
        }
    }
}
