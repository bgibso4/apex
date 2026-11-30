import ScreenModels
import SwiftUI

/// The page of a program's screen: its top card, the Weeks | Progression switch, the chosen half, and the sheet a
/// row of Progression opens. A program's preview and the overview of the active one are both built on it, each
/// with its own top card. Design: APEX README, "Lists, search, filters" › Program overview and Program preview.
struct ProgramPage<TopCard: View>: View {
    let title: String
    @Bindable var content: ProgramContentModel
    @ViewBuilder let topCard: TopCard

    /// The side the tab's content comes in from: the side moved toward.
    @State private var arrivalEdge = HorizontalEdge.trailing

    var body: some View {
        PushedPage(title: title) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                VStack(spacing: Tokens.Spacing.cardGap) {
                    topCard
                    SegmentSwitch(segments: ProgramTab.allCases.map { ($0.title, $0) }, selection: tab)
                }
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                    switch content.tab {
                    case .weeks:
                        ForEach(content.blocks) { block in
                            WeeksBlockCard(block: block, openWeeks: content.openWeeks, toggle: content.toggle(week:))
                        }
                    case .progression:
                        ProgressionView(content: content)
                    }
                }
                .slidesIn(from: arrivalEdge, on: content.tab)
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .sheet(item: $content.sheet) { sheet in
            switch sheet {
            case .lift(let plan): LiftSheet(plan: plan)
            case .block(let plan): BlockSheet(plan: plan)
            }
        }
    }

    /// The switch's choice. The new tab's content comes in from the side it sits on.
    private var tab: Binding<ProgramTab> {
        Binding(
            get: { content.tab },
            set: { chosen in
                arrivalEdge = chosen > content.tab ? .trailing : .leading
                content.tab = chosen
            }
        )
    }
}
