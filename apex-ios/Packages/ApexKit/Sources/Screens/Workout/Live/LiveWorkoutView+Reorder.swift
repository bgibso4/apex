import ScreenModels
import SwiftUI

extension LiveWorkoutView {
    /// Reorder's bar while the Exercises part is in its reorder state (Ben, 2026-12-22: in place, not in a sheet), as
    /// Edit sets' bar: ✕ keeps nothing, the title, and the blue ✓ keeps the order. The move between the cards and the
    /// rows is the quick one (Ben's taste: no slow motion).
    @ToolbarContentBuilder
    var reorderBar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Close", systemImage: "xmark") { withAnimation(Tokens.Motion.quick) { model.cancelReorder() } }
                .tint(Tokens.Color.text)
                .accessibilityIdentifier("live.reorder.close")
        }
        ToolbarItem(placement: .principal) {
            Text("Reorder")
                .font(Tokens.Typography.miniTitle)
                .foregroundStyle(Tokens.Color.text)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Save", systemImage: "checkmark") { withAnimation(Tokens.Motion.quick) { model.keepReorder() } }
                .buttonStyle(.glassProminent)
                .tint(Tokens.Color.accent)
                .accessibilityIdentifier("live.reorder.keep")
        }
    }
}
