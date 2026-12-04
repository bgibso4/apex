#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Old records exhibit (segment 11): picks the old app's database file in the system's file importer
    /// and brings its records over into APEX Dev's database, which must be empty, then shows the report. A
    /// designed state's database is made in memory, and has none.
    struct OldRecordsExhibit: View {
        let model: BringOverModel?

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
            .navigationTitle(LabExhibit.oldRecords.title)
        }
    }

    /// The button, the file importer, and the report of the last import.
    private struct Controls: View {
        @Bindable var model: BringOverModel

        var body: some View {
            Eyebrow(text: "APEX Dev's database")
            Card {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    Text(
                        "Pick an Export Backup of the old app (Settings, Export Backup, saved to Files): its runs, sessions, sets "
                            + "and est. 1RMs come over, in this phone's time zone. The old file is only read. "
                            + "APEX Dev must be empty first: empty it in Sample history."
                    )
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    Button("Choose the old app's file") { model.isPicking = true }
                        .buttonStyle(.primary)
                }
            }
            .fileImporter(isPresented: $model.isPicking, allowedContentTypes: [.data]) { result in
                if case .success(let file) = result { model.bringOver(from: file) }
            }
            .failureAlert("Old records", failure: $model.failure)
            // The report as Settings will word it (`BringOverReport`), as plain lines until Settings draws it.
            let report = model.report
            let figures = report?.figures.map { "\($0.label) \($0.text)" } ?? []
            let lines =
                (report.map { [$0.read] } ?? []) + figures + (report?.broughtOver ?? []) + (report?.leftOut ?? [])
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
    }
#endif
