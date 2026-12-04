import ScreenModels
import SwiftUI

/// Past programs (issue 285; decisions 2026-12-04-past-programs, mock h-b-list): every run that has ended, one card
/// each under the year it ended, the newest first. A card is the Programs card turned to the past (its dates as the
/// eyebrow, "Ended early" in grey on a run that stopped short, the weeks in moss, Sessions · Weeks · PRs) and opens
/// that run's Program summary. With none, the line Progress's card says. Pushed from Progress's Past programs card
/// and from Programs' history button.
struct PastProgramsScreen: View {
    let model: PastProgramsModel

    private static let title = "Past programs"

    /// Programs' gaps (the mock is the Library demo's list): cards 8 apart, a year's label 20 below the card before.
    private enum Gap {
        static let card: CGFloat = 8
        static let year: CGFloat = 20
        static let empty: CGFloat = 40
    }

    var body: some View {
        PushedPage(title: Self.title) {
            VStack(alignment: .leading, spacing: Gap.year) {
                switch model.years {
                case .loaded(let years) where years.isEmpty:
                    PastProgramsEmptyText()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Gap.empty)
                case .loaded(let years):
                    ForEach(years) { year in
                        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                            SectionLabel(text: year.year)
                            VStack(spacing: Gap.card) {
                                ForEach(year.runs) { run in
                                    Button {
                                        model.open(run)
                                    } label: {
                                        ProgramCardView(card: run.card)
                                    }
                                    .buttonStyle(.cardPress)
                                }
                            }
                        }
                    }
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear(perform: model.appear)
    }
}

/// "None yet" over "A program shows here once it ends": the empty Past programs card's words (h-empty), and the page's.
struct PastProgramsEmptyText: View {
    /// All exercises' card's gap between its two lines (`ProgressScreen`'s `exercisesLine`), as the mock draws them.
    private static let lineGap: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Self.lineGap) {
            Text("None yet")
                .font(Tokens.Typography.cardName)
                .foregroundStyle(Tokens.Color.text)
            Text("A program shows here once it ends")
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textMuted)
        }
    }
}
