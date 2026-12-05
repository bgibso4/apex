import ScreenModels
import SwiftUI

extension ExerciseCardView {
    /// What Edit sets' taps do on the open card.
    struct Editing {
        /// Whether a set, by its number, shows a bin: not logged, not running, not the exercise's only set.
        let canRemove: (Int) -> Bool
        /// What keeps a set's row its own while the sets after a removed one close up.
        let key: (Int) -> Int
        let remove: (Int) -> Void
        let add: () -> Void
    }

    /// The open card's foot: Add set in Edit sets (plan 2026-12-03-edit-sets), Detail · Swap · Note otherwise, with
    /// Add set above them in a workout without a program (its mock 4a).
    @ViewBuilder var foot: some View {
        if let editing {
            addSetButton(editing.add)
        } else if let addSet {
            addSetButton(addSet)
            pills
        } else {
            pills
        }
    }

    private func addSetButton(_ action: @escaping () -> Void) -> some View {
        AddSetButton(action: action)
            .padding(.top, Metric.footTop)
            .accessibilityIdentifier("live.addSet.\(card.id)")
    }

    /// Detail · Swap · Note, three tonal pills in a row (workout-decisions, the locked controls: "34pt tonal pills
    /// (pill radius, 13/600), no hairline above them. The tap area stays 44pt"). Swap's place stays empty once a set
    /// is logged, and on an added exercise (defaults).
    /// Design: design/export/app/live.dc.html (`display:flex;gap:8px;margin-top:10px`, each `flex:1`).
    private var pills: some View {
        HStack(spacing: Metric.footGap) {
            footPill("Detail", id: "live.detail.\(card.id)", action: actions.detail)
            if let swap = card.swap {
                footPill(swap, id: "live.swap.\(card.id)", action: actions.swap)
            } else {
                Color.clear.frame(maxWidth: .infinity)
            }
            footPill("Note", id: "live.note.\(card.id)", action: actions.note)
        }
        .padding(.top, Metric.footTop)
    }

    private func footPill(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.text)
                        .frame(maxWidth: .infinity, minHeight: Metric.footPill)
                        .background(Tokens.Color.tonalFill, in: Capsule())
                        .frame(minHeight: Tokens.Size.tapTarget)
                }
            )
            .accessibilityIdentifier(id)
    }
}
