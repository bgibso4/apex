#if DEBUG
    import ScreenModels
    import SwiftUI
    import TestSupport

    /// The lab's Card press exhibit (Ben, 2026-11-30: "pressing a card doesn't really give us anything. The brief
    /// press in when holding a card is fine."). Programs' real cards in a list that scrolls, each pushing its real
    /// screen as Programs does, pressed with the values on trial. Every control starts on what the app ships
    /// (`CardPressStyle.shippedTrials`).
    struct PressExhibit: View {
        @State private var trials = CardPressStyle.shippedTrials
        @State private var pushed: HomeDestination?

        /// The Library demo's programs, read from a store of their own: Pillars active in week 3 of 11.
        @MainActor private static let programs = DesignedState.programsActive.appModel().home.programs

        var body: some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                controls
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                ScrollView {
                    VStack(spacing: Tokens.Spacing.cardGap) {
                        ForEach(Self.cards) { card in
                            Button {
                                open(card.id)
                            } label: {
                                ProgramCardView(card: card)
                            }
                            .buttonStyle(CardPressStyle(trials: trials))
                        }
                    }
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                    .padding(.vertical, Tokens.Spacing.sectionLabelGap)
                }
            }
            .padding(.top, Tokens.Spacing.sectionLabelGap)
            .background { ScreenField() }
            .navigationTitle(LabExhibit.press.title)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $pushed) { destination in
                switch destination {
                case .preview(let preview): ProgramPreviewScreen(model: preview)
                case .overview(let overview): ProgramOverviewScreen(model: overview)
                case .programs, .session, .calendar, .history, .sessionDetail, .summary, .settings, .bringOverReport,
                    .backup, .backupCopy,
                    .exercise, .pastPrograms:
                    EmptyView()
                }
            }
        }

        private static var cards: [ProgramCard] {
            guard case .loaded(let sections) = programs.content else { return [] }
            return sections.flatMap(\.cards)
        }

        /// As Programs opens a card: the active program its overview, another its preview. What they do inside
        /// (Start, the menu) goes nowhere here.
        private func open(_ id: ProgramCard.ID) {
            if let preview = Self.programs.preview(of: id, started: {}) {
                pushed = .preview(preview)
            } else if case .loaded(let active?) = Self.programs.activeCard, active.id == id,
                let overview = Self.programs.overview(browse: {}, changed: {})
            {
                pushed = .overview(overview)
            }
        }

        private var controls: some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                control("Depth", $trials.depth) { "\(Int(($0 * 100).rounded()))%" }
                control("Hold", $trials.hold) { "\(Int(($0 * 1000).rounded())) ms" }
                control("Comes in", $trials.comesIn) { $0.title }
                control("Dim", $trials.dim) { $0 == 1 ? "None" : "\(Int(($0 * 100).rounded()))%" }
                control("Starts", $trials.starts) { $0.title }
                Text(
                    """
                    Tap a card as you would, then come back. Every control starts on what ships, Ben's picks of \
                    1 December. Dim: the design's m11 tile dims a held card to 85% under Press in too; m11 chose \
                    Press in over Dim only. On touch: shown as the finger lands, where iOS says a quick tap only as \
                    it lifts; a scroll that starts on a card, or a touch that stops the list, shows a press too.
                    """
                )
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }

        private func control<Value>(
            _ name: String, _ trial: Binding<LabTrial<Value>>, _ label: @escaping (Value) -> String
        ) -> some View {
            HStack(spacing: Tokens.Spacing.cardGap) {
                Text(name)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(width: Self.nameWidth, alignment: .leading)
                Picker(name, selection: trial.tried) {
                    ForEach(trial.wrappedValue.options, id: \.self) { option in
                        Text(label(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }
        }

        /// Wide enough for "Comes in" at the value font, so the pickers line up. Not a design measurement: the lab
        /// has no mock.
        private static let nameWidth: CGFloat = 70
    }
#endif
