import ScreenModels
import SwiftUI

/// The app's data could not be read: said in the place the data would have been, with the reason as the store gave
/// it. Never an empty screen, which is what no data looks like (AGENTS.md, "Data").
/// Not a designed state: the system's own unavailable-content view, in the tokens' type and colours.
struct StorageFailedView: View {
    let failure: StorageFailure

    var body: some View {
        ContentUnavailableView {
            Label("Could not read your data", systemImage: "exclamationmark.triangle")
                .font(Tokens.Typography.screenTitle)
                .foregroundStyle(Tokens.Color.text)
        } description: {
            // Selectable: the phone has no console, so this text is how the reason leaves it.
            Text(failure.reason)
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textSecondary)
                .textSelection(.enabled)
        }
    }
}
