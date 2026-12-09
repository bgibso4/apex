import SwiftUI

/// A button's words, or the system's small spinner in their place while what it does is under way (the Backup
/// screens: "the button or row shows the system's small spinner in place of its words",
/// `docs/decisions/2026-12-08-backup-copy-button/page.html`). The words stay laid out, hidden, so the button keeps its
/// size.
struct WorkingLabel: View {
    let title: String
    let isWorking: Bool

    var body: some View {
        Text(title)
            .opacity(isWorking ? 0 : 1)
            .overlay {
                if isWorking { ProgressView().controlSize(.small) }
            }
    }
}
