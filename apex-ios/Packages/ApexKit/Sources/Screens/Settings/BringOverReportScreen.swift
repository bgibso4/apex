import ScreenModels
import SwiftUI

/// What Settings' Bring over old records brought over and left out, pushed over Settings once the import went
/// through (Ben's pick 8, 2026-12-04; plan import-in-the-real-app, PR 3). No mock draws it: it is Settings' own
/// grouped cards, the figures in the centred stats every card's foot uses, and the words are `BringOverReport`'s,
/// for Ben's eye as built. Back goes to Settings, where the row is gone by then.
struct BringOverReportScreen: View {
    let report: BringOverReport

    /// Settings' gap between one group's foot and the next label.
    private static let groupGap: CGFloat = 22

    var body: some View {
        PushedPage(title: "Old records brought over") {
            VStack(spacing: Self.groupGap) {
                SettingsGroup(label: "Brought over", footer: report.read) {
                    StatCells(stats: report.figures)
                        .padding(.vertical, Tokens.Spacing.cardPaddingVertical)
                    lines(report.broughtOver)
                }
                if !report.leftOut.isEmpty {
                    SettingsGroup(label: "Left out") { lines(report.leftOut) }
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }

    /// One row a line, with no control.
    private func lines(_ lines: [String]) -> some View {
        ForEach(lines, id: \.self) { line in
            SettingsRow(name: line) { EmptyView() }
        }
    }
}
