#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Backup (issue 224): APEX Dev's copies in its own iCloud Drive folder, until Settings › Backup has
    /// Ben's mocks. The last copy, the last failure, Make a copy now, the copies with their size, and Restore this
    /// copy after the system's dialog. Built from the lab's own parts: it has no mock.
    struct BackupExhibit: View {
        let model: BackupLabModel?

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    if let model {
                        Controls(model: model)
                    } else {
                        Text("Only on the app's own database: a designed state's, or a UI test's, makes no copies.")
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
            }
            .background { ScreenField() }
            .navigationTitle(LabExhibit.backup.title)
        }
    }

    private struct Controls: View {
        @Bindable var model: BackupLabModel

        var body: some View {
            Eyebrow(text: "APEX Dev's iCloud Drive")
            Card {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    Text(lastCopy)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.text)
                    if let failure = model.status.lastFailure {
                        Text("Last failure · \(BackupLabModel.moment(failure.failedAt)) · \(failure.reason)")
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                    Button("Make a copy now") { Task { await model.copyNow() } }
                        .buttonStyle(.primary)
                    if model.canUndo {
                        Button("Undo the last restore") { model.ask(.undo) }
                            .buttonStyle(.tonal)
                            .dialog(for: .undo, model: model)
                    }
                }
            }
            .disabled(model.isWorking)
            .failureAlert("Backup", failure: $model.failure)
            if let said = model.said {
                Text(said)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            Eyebrow(text: "Copies")
            copies
                .task { await model.read() }
        }

        private var lastCopy: String {
            guard let made = model.status.lastCopy else { return "No copy made yet" }
            return "Last copy · \(BackupLabModel.moment(made))"
        }

        @ViewBuilder private var copies: some View {
            switch model.copies {
            case nil:
                ProgressView()
            case .failed(let failure):
                Text(failure.reason)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            case .loaded(let copies) where copies.isEmpty:
                Text("None in the folder yet.")
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            case .loaded(let copies):
                ForEach(copies, id: \.name) { copy in
                    Card {
                        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                            Text(BackupLabModel.line(copy))
                                .font(Tokens.Typography.value)
                                .foregroundStyle(Tokens.Color.text)
                            Button("Restore this copy") { model.ask(.restore(copy)) }
                                .buttonStyle(.tonal)
                                .dialog(for: .restore(copy), model: model)
                        }
                    }
                    .disabled(model.isWorking)
                }
            }
        }
    }

    extension View {
        /// The system's dialog for `ask`, on the button that asks it.
        fileprivate func dialog(for ask: BackupLabModel.Ask, model: BackupLabModel) -> some View {
            confirmationDialog(
                ask.title,
                isPresented: Binding {
                    model.asking == ask
                } set: {
                    if !$0, model.asking == ask { model.asking = nil }
                },
                titleVisibility: .visible
            ) {
                Button(ask.action, role: .destructive) { Task { await model.confirm(ask) } }
            }
        }
    }
#endif
