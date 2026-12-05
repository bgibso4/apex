import ScreenModels
import SwiftUI

/// Progress's Past programs card (decisions 2026-12-04-past-programs, p1): the latest past program as Past programs
/// draws it, its body opening that program's summary, then a quiet footer row inside the card, "All past programs ·
/// 4" with All exercises' chevron, opening the page. Each part presses alone, as Recent PRs' rows do. With none
/// yet, the card says so and does nothing (p1-progress-latest-empty); a read that failed, the failure.
struct PastProgramsCard: View {
    let model: PastProgramsModel
    let openLatest: () -> Void
    let openAll: () -> Void

    private enum Metric {
        /// Recent PRs' "Show all 29" row: 44 tall.
        static let footer: CGFloat = 44
    }

    var body: some View {
        switch model.years {
        case .loaded(let years): card(latest: years.first?.runs.first)
        // A read that failed says so, never "None yet".
        case .failed(let failure): Card { StorageFailedView(failure: failure) }
        }
    }

    @ViewBuilder private func card(latest: PastRun?) -> some View {
        if let latest {
            Card(padding: .card(top: 0, bottom: 0, sides: 0)) {
                VStack(spacing: 0) {
                    Button(action: openLatest) {
                        ProgramCardContent(card: latest.card)
                            .padding(ProgramCardView.padding)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    Hairline()
                    Button(action: openAll) { footer }
                        .buttonStyle(.plain)
                }
            }
        } else {
            Card { PastProgramsEmptyText().frame(maxWidth: .infinity, alignment: .leading) }
        }
    }

    private var footer: some View {
        HStack {
            Text("All past programs · \(model.count)")
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(Tokens.Typography.eyebrow)
                .foregroundStyle(Tokens.Color.textMuted)
        }
        .padding(.horizontal, Tokens.Spacing.cardPaddingHorizontal)
        .frame(minHeight: Metric.footer)
        .contentShape(.rect)
    }
}
