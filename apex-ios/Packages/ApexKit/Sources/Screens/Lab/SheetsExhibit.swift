#if DEBUG
    import ScreenModels
    import SwiftUI
    import TestSupport

    /// The lab's Sheets exhibit (Ben, 2026-12-07: "You could just show with the sheets on there"): every sheet the app
    /// presents, shortest first (`LabSheet`). A row opens the app itself over the lab, on its designed state's sample
    /// data in memory, with that sheet open over its own screen, as the app opens it: the sheet is the app's own view
    /// and its own presentation, nothing drawn for the lab. Closing the sheet leaves its screen; the ✕ in a bar above the
    /// app comes back to the list.
    public struct SheetsExhibit: View {
        /// The row tapped, and the app it opened.
        @State private var opened: Opened?

        public init() {}

        public var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    Text("Each sheet opens tall enough to show everything in it; drag any of them up to full height.")
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    ListSection(title: "Shortest to tallest") {
                        ForEach(Array(LabSheet.allCases.enumerated()), id: \.element) { index, sheet in
                            if index > 0 { Hairline() }
                            Button {
                                opened = Opened(sheet: sheet, app: sheet.appModel())
                            } label: {
                                ListRow(name: sheet.title, line: sheet.screen)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
            }
            .background { ScreenField() }
            .navigationTitle(LabExhibit.sheets.title)
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $opened) { opened in
                // The ✕ has a bar of its own over the app, so it never covers one of the app's own buttons.
                VStack(spacing: 0) {
                    Button("Back to the lab", systemImage: "xmark") { self.opened = nil }
                        .sheetGlassButton()
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, Tokens.Spacing.screenPadding)
                    RootScreen(model: opened.app)
                }
                .background { ScreenField() }
            }
        }
    }

    /// A row's sheet and the app opened for it: made once, at the tap, so the sheet keeps what is typed into it.
    private struct Opened: Identifiable {
        let sheet: LabSheet
        let app: AppModel

        var id: LabSheet { sheet }
    }
#endif
