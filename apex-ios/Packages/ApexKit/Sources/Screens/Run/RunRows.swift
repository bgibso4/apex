import ScreenModels
import SwiftUI

/// Runs' rows in a card, a hairline between each: the tab's Recent runs and each month on Runs (run-decisions 9a). A
/// row opens its run's detail sheet, with the system's plain press.
/// Design: design/export/app/run.dc.html (`border-top:1px solid #20232A` from the second row).
struct RunRows: View {
    let rows: [RunRow]
    let open: (UUID) -> Void

    var body: some View {
        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
            if index > 0 { Hairline() }
            Button {
                open(row.id)
            } label: {
                RunRowView(row: row).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}
