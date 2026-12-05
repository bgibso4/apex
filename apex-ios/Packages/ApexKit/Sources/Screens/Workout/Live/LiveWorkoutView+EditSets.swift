import ScreenModels
import SwiftUI

extension LiveWorkoutView {
    /// Edit sets' bar, as Edit session's (plan 2026-12-03-edit-sets; mock D): ✕, the title, and ✓ grey until a
    /// change. ✕ with a change asks Edit session's question.
    @ToolbarContentBuilder
    var editingBar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Close", systemImage: "xmark") { withAnimation(Tokens.Motion.smooth) { model.closeSets() } }
                .barMark()
                .tint(Tokens.Color.text)
                .accessibilityIdentifier("live.editSets.close")
                .confirmationDialog(
                    "Discard changes?",
                    isPresented: $model.isAskingToDiscardSets,
                    titleVisibility: .hidden
                ) {
                    Button("Discard Changes", role: .destructive) {
                        withAnimation(Tokens.Motion.smooth) { model.discardSets() }
                    }
                    Button("Keep Editing", role: .cancel) {}
                } message: {
                    Text("Discard your changes to these sets?")
                }
        }
        ToolbarItem(placement: .principal) {
            Text("Edit sets")
                .font(Tokens.Typography.miniTitle)
                .foregroundStyle(Tokens.Color.text)
        }
        ToolbarItem(placement: .topBarTrailing) {
            if model.canKeepSets {
                Button("Save", systemImage: "checkmark") { withAnimation(Tokens.Motion.smooth) { model.keepSets() } }
                    .barMark()
                    .buttonStyle(.glassProminent)
                    .tint(Tokens.Color.accent)
                    .accessibilityIdentifier("live.editSets.keep")
            } else {
                Button("Save", systemImage: "checkmark") {}
                    .barMark()
                    .tint(Tokens.Color.textMuted)
                    .accessibilityIdentifier("live.editSets.keep")
            }
        }
    }
}
