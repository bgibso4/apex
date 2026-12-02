import ScreenModels
import SwiftUI

/// Sessions, Show all's page: every session of the exercise, a card a month, the newest first, each row opening
/// its Session detail (exercise turn 21: "month cards").
/// Design: design/export/app/exercise.dc.html (a month's label with the number's name at its right,
/// `margin:0 2px 8px`; the card `padding:0 16px`; the rows the card's).
struct ExerciseSessionsScreen: View {
    let model: ExerciseDetailModel

    private enum Metric {
        static let labelToCard: CGFloat = 8
    }

    var body: some View {
        PushedPage(title: "Sessions") {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                switch model.page {
                case .loaded(let page): content(page)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear { model.appear() }
    }

    @ViewBuilder
    private func content(_ page: ExerciseDetailPage) -> some View {
        ForEach(page.months) { month in
            VStack(alignment: .leading, spacing: Metric.labelToCard) {
                SectionLabel(text: month.title, note: page.isMainLift ? "Est. 1RM" : "RPE")
                Card(padding: .card(top: 0, bottom: 0)) {
                    VStack(spacing: 0) {
                        ForEach(month.sessions) { session in
                            if session.id != month.sessions.first?.id { Hairline() }
                            Button {
                                model.open(session)
                            } label: {
                                ExerciseSessionRow(session: session, isMainLift: page.isMainLift)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}
