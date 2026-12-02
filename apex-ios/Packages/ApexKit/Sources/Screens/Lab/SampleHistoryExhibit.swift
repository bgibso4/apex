#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Sample history exhibit (APEX Dev, 2026-12-01): fills APEX Dev's database with weeks of Pillars
    /// done, so History, PRs, the "Last …" lines and Workout complete have something to show, or empties it. Each
    /// asks in the system's dialog first. A designed state's database is made in memory, and has neither.
    struct SampleHistoryExhibit: View {
        let model: SampleHistoryModel?

        var body: some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                if let model {
                    Controls(model: model)
                } else {
                    Text("Only on the app's own database: a designed state's is made in memory.")
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.top, Tokens.Spacing.contentTop)
            .frame(maxHeight: .infinity, alignment: .top)
            .background { ScreenField() }
            .navigationTitle(LabExhibit.history.title)
        }
    }

    /// The two buttons, their dialogs, and what was done last.
    private struct Controls: View {
        @Bindable var model: SampleHistoryModel

        var body: some View {
            Eyebrow(text: "APEX Dev's database")
            Card {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    Text(
                        "Fill keeps the program the app is on and the day it started, or starts Pillars three "
                            + "weeks before this week, and does every session before today, as planned. Every "
                            + "exercise gets a last weight and every main lift an est. 1RM. Empty removes "
                            + "everything. Both replace what is there."
                    )
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    Button("Fill with sample history") { model.ask(.fill) }
                        .buttonStyle(.primary)
                        .dialog(for: .fill, model: model)
                    Button("Empty the database") { model.ask(.empty) }
                        .buttonStyle(.tonal)
                        .dialog(for: .empty, model: model)
                }
            }
            .failureAlert("Sample history", failure: $model.failure)
            if let said = model.said {
                Text(said)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
    }

    extension View {
        /// The system's dialog for `ask`, on the button that asks it: iOS 27 draws it as a bubble pointing there.
        fileprivate func dialog(for ask: SampleHistoryModel.Ask, model: SampleHistoryModel) -> some View {
            confirmationDialog(
                ask.title,
                isPresented: Binding {
                    model.asking == ask
                } set: {
                    if !$0, model.asking == ask { model.asking = nil }
                },
                titleVisibility: .visible
            ) {
                Button(ask.action, role: .destructive) { model.confirm(ask) }
            }
        }
    }
#endif
