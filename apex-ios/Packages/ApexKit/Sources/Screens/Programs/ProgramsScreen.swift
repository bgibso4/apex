import ScreenModels
import SwiftUI
import TestSupport

/// Programs (the Library): the built-in programs as cards, the active one alone under "Active".
/// Design: APEX README, "Lists, search, filters" › Programs; overview-decisions, Library turns 1 to 4.
struct ProgramsScreen: View {
    let model: ProgramsModel
    /// A card opens its program: the active one its overview, another its preview.
    let open: (ProgramCard.ID) -> Void
    /// The history button: Past programs (decisions 2026-12-04-past-programs, h1).
    let openPastPrograms: () -> Void

    private static let title = "Programs"

    /// The Library demo's gaps, where the README's are 12 and 24: its list is one column 8 apart, and a section's
    /// label stands 12 more below the card before it (`gap:8px`; "All programs" at `margin:12px 2px 0`).
    private enum Gap {
        static let card: CGFloat = 8
        static let section: CGFloat = 20
    }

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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // The app's round glass bar button, with History's glyph: program history (Ben, 2026-12-04: h1).
                Button("Past programs", systemImage: "clock.arrow.circlepath", action: openPastPrograms)
                    .tint(Tokens.Color.text)
                    .accessibilityIdentifier("programs.pastPrograms")
            }
        }
    }

    private func list(of sections: [ProgramsSection]) -> some View {
        PushedPage(title: Self.title) {
            VStack(alignment: .leading, spacing: Gap.section) {
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                        if let label = section.label {
                            // A label arrives with the card under it.
                            SectionLabel(text: label)
                                .risesIn(order: section.cardsBefore)
                        }
                        VStack(spacing: Gap.card) {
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
    private func card(_ card: ProgramCard) -> some View {
        Button {
            open(card.id)
        } label: {
            ProgramCardView(card: card)
        }
        .buttonStyle(.cardPress)
        .accessibilityIdentifier("program.\(card.id)")
    }
}

#Preview("programs.active") {
    RootScreen(model: DesignedState.programsActive.appModel())
}
