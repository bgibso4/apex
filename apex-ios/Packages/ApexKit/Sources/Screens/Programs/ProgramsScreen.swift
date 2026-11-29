import ScreenModels
import SwiftUI
import TestSupport

/// Programs (the Library): the built-in programs as cards, the active one alone under "Active".
/// Design: APEX README, "Lists, search, filters" › Programs; overview-decisions, Library turns 1 to 4.
struct ProgramsScreen: View {
    let model: ProgramsModel
    /// A card that is not the active program's opens that program's preview.
    let open: (ProgramCard.ID) -> Void

    /// A label sits this far in from its cards' edge (design/export/app/library.dc.html).
    private static let labelInset: CGFloat = 2

    var body: some View {
        Group {
            switch model.content {
            case .loaded(let sections): list(of: sections)
            case .failed(let failure): StorageFailedView(failure: failure)
            }
        }
        .background { ScreenField() }
        .navigationTitle("Programs")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.refresh() }
    }

    private func list(of sections: [ProgramsSection]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        if let label = section.label {
                            Eyebrow(text: label)
                                .padding(.horizontal, Self.labelInset)
                        }
                        VStack(spacing: Tokens.Spacing.cardGap) {
                            ForEach(section.cards) { card in
                                if card.isActive {
                                    // Opens the program's overview, which is not built yet.
                                    ProgramCardView(card: card)
                                } else {
                                    Button {
                                        open(card.id)
                                    } label: {
                                        ProgramCardView(card: card)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("program.\(card.id)")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.top, Tokens.Spacing.contentTop)
        }
    }
}

#Preview("programs.active") {
    RootScreen(model: DesignedState.programsActive.appModel())
}
