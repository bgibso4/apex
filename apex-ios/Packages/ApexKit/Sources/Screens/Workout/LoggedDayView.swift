import ScreenModels
import SwiftUI

/// What else was logged on the day the Workout tab shows: its label ("Logged today") over one card of rows, a
/// hairline between each, as a session's lists are laid out. A row opens what it is, with the system's plain press,
/// as Runs' rows do. Design: workout-decisions 5b and 10a; design/export/app/workout.dc.html (`alsoTitle`, `cardOf`).
struct LoggedDayView: View {
    let logged: LoggedDay
    let open: (LoggedRow) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
            SectionLabel(text: logged.title)
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    ForEach(Array(logged.rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 { Hairline() }
                        Button {
                            open(row)
                        } label: {
                            ListRow(name: row.name, line: row.line, amount: row.amount, unit: row.unit)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
