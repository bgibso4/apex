import ScreenModels
import SwiftUI
import TestSupport

/// Programs (the Library): the built-in programs as cards, the active one alone under "Active".
/// Design: APEX README, "Lists, search, filters" › Programs; overview-decisions, Library turns 1 to 4.
struct ProgramsScreen: View {
    let model: ProgramsModel
    /// A card that is not the active program's opens that program's preview.
    let open: (ProgramCard.ID) -> Void

    private static let title = "Programs"

    var body: some View {
        Group {
            switch model.content {
            case .loaded(let sections): list(of: sections)
            case .failed(let failure):
                // Not a page that scrolls: the system's own small title, and no large one.
                StorageFailedView(failure: failure)
                    .navigationTitle(Self.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .background { ScreenField() }
        .onAppear { model.refresh() }
    }

    private func list(of sections: [ProgramsSection]) -> some View {
        PushedPage(title: Self.title) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        if let label = section.label {
                            // A label arrives with the card under it.
                            SectionLabel(text: label)
                                .risesIn(order: section.cardsBefore)
                        }
                        VStack(spacing: Tokens.Spacing.cardGap) {
                            ForEach(Array(section.cards.enumerated()), id: \.element.id) { index, card in
                                self.card(card)
                                    .risesIn(order: section.cardsBefore + index)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
    }
}

extension ProgramsScreen {
    /// A program's card. The active one opens the program's overview, which is not built yet; another opens its
    /// preview.
    @ViewBuilder private func card(_ card: ProgramCard) -> some View {
        if card.isActive {
            ProgramCardView(card: card)
        } else {
            Button {
                open(card.id)
            } label: {
                ProgramCardView(card: card)
            }
            .buttonStyle(.cardPress)
            .accessibilityIdentifier("program.\(card.id)")
        }
    }
}

#Preview("programs.active") {
    RootScreen(model: DesignedState.programsActive.appModel())
}
